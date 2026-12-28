'use client'

import { useCallback, useRef, useState } from 'react'
import type { ReactNode } from 'react'

import { SegmentedControl } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { readSnapshot, useSnapshot } from '@/lib/returnPosition'

import { fetchTranslation, requestTranslation } from '../api/readingAids'
import { useReadingAid } from '../hooks/useReadingAid'

import { ArticleBody } from './ArticleBody'
import { ReadingAidProgress } from './ReadingAidProgress'
import classes from './TranslatableBody.module.css'

import type { ArticleTranslation } from '../api/types'

const LANGUAGES = [
  { value: 'original', label: '原文' },
  { value: 'translation', label: '日本語' },
]

interface Props {
  articleId: number
  html: string
  // 切り替えと同じ行に並べる。
  children?: ReactNode
}

export function TranslatableBody({ articleId, html, children }: Props) {
  const name = `translation-${articleId}`
  const languageName = `${name}-language`
  const [language, setLanguage] = useState(
    () => readSnapshot<string>(languageName) ?? 'translation',
  )
  useSnapshot(languageName, language)
  const controlRef = useRef<HTMLDivElement>(null)
  const waitingRef = useRef((readSnapshot<ArticleTranslation>(name)?.body ?? null) === null)

  const load = useCallback(async (id: number, signal: AbortSignal) => {
    const translation = await fetchTranslation(id, signal)
    if (signal.aborted) return translation
    // 原文を読み進めている途中で、読んでいる所を入れ替えない。
    const reading = (controlRef.current?.getBoundingClientRect().bottom ?? 0) < 0
    if (waitingRef.current && translation.body !== null && reading) setLanguage('original')
    waitingRef.current = translation.body === null
    return translation
  }, [])
  const { data, error, refresh, writing, failure, request } = useReadingAid(
    name,
    articleId,
    load,
    requestTranslation,
  )
  const translated = data?.body ?? null
  const shown = translated !== null || writing ? language : 'original'

  const choose = (value: string) => {
    setLanguage(value)
    if (value === 'translation' && translated === null && !writing) void request()
  }

  return (
    <>
      <div className={classes.tools} data-loading={data === null || undefined}>
        {error !== null && (
          <div className={classes.alert}>
            <ErrorAlert
              message={`日本語訳を読み込めません: ${error}`}
              onRetry={() => void refresh()}
            />
          </div>
        )}
        {data?.available && (
          <>
            <SegmentedControl
              ref={controlRef}
              aria-label='本文の言語'
              data={LANGUAGES}
              value={shown}
              onChange={choose}
            />
            <ReadingAidProgress
              writing={writing}
              label={data.status === 'running' ? '翻訳中' : '順番待ち'}
            />
            {failure !== null && (
              <div className={classes.alert}>
                <ErrorAlert message={`翻訳できませんでした: ${failure}`} />
              </div>
            )}
          </>
        )}
        {children}
      </div>
      <ArticleBody html={translated !== null && shown === 'translation' ? translated : html} />
    </>
  )
}
