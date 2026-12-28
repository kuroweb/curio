'use client'

import type { ReactNode } from 'react'

import { SegmentedControl } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'

import { ArticleBody } from './ArticleBody'
import { ReadingAidProgress } from './ReadingAidProgress'
import classes from './TranslatableBody.module.css'

import type { Translation } from '../hooks/useTranslation'

const LANGUAGES = [
  { value: 'original', label: '原文' },
  { value: 'translation', label: '日本語' },
]

interface Props {
  translation: Translation
  html: string
  // 切り替えと同じ行に並べる。
  children?: ReactNode
}

export function TranslatableBody({ translation, html, children }: Props) {
  const { controlRef, data, error, refresh, writing, failure, translated, shown, choose } =
    translation

  return (
    <>
      <div className={classes.tools} data-loading={data === null || undefined}>
        {error !== null && (
          <div className={classes.alert}>
            <ErrorAlert message={`日本語訳を読み込めません: ${error}`} onRetry={refresh} />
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
