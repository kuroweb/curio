'use client'

import { useCallback, useRef, useState } from 'react'
import type { ReactNode } from 'react'

import { Box, SegmentedControl } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'

import { fetchTranslation, requestTranslation } from '../api/readingAids'
import { useReadingAid } from '../hooks/useReadingAid'

import { ReadingAidRequest } from './ReadingAidRequest'

const LANGUAGES = [
  { value: 'translation', label: '日本語' },
  { value: 'original', label: '原文' },
]

interface Props {
  articleId: number
  text: string
  children: (text: string) => ReactNode
}

export function TranslatableBody({ articleId, text, children }: Props) {
  const [language, setLanguage] = useState<string | null>(null)
  const controlRef = useRef<HTMLDivElement>(null)

  const fetchAndShow = useCallback(async (id: number, signal: AbortSignal) => {
    const translation = await fetchTranslation(id, signal)
    if (translation.body !== null && !signal.aborted) {
      // 原文を読み進めている途中で、読んでいる所を入れ替えない。
      const reading = (controlRef.current?.getBoundingClientRect().bottom ?? 0) < 0
      setLanguage((current) => current ?? (reading ? 'original' : 'translation'))
    }
    return translation
  }, [])
  const { data, error, refresh, requesting, requestError, request } = useReadingAid(
    articleId,
    fetchAndShow,
    requestTranslation,
  )
  const translated = data?.body ?? null

  return (
    <>
      <Box ref={controlRef} mb='md'>
        {error !== null && (
          <ErrorAlert
            message={`日本語訳を読み込めません: ${error}`}
            onRetry={() => void refresh()}
          />
        )}
        {data?.available && (
          <ReadingAidRequest
            aid={data}
            requesting={requesting}
            requestError={requestError}
            label='日本語で読む'
            writingLabel='翻訳中'
            onRequest={() => void request()}
          />
        )}
        {translated !== null && (
          <SegmentedControl
            aria-label='本文の言語'
            data={LANGUAGES}
            value={language ?? 'original'}
            onChange={setLanguage}
          />
        )}
      </Box>
      {children(translated !== null && language === 'translation' ? translated : text)}
    </>
  )
}
