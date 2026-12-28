import { useCallback, useRef, useState } from 'react'

import { readSnapshot, useSnapshot } from '@/lib/returnPosition'

import { fetchTranslation, requestTranslation } from '../api/readingAids'

import { useReadingAid } from './useReadingAid'

import type { ArticleTranslation } from '../api/types'

export function useTranslation(articleId: number) {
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

  return { controlRef, data, error, refresh, writing, failure, translated, shown, choose }
}

export type Translation = ReturnType<typeof useTranslation>
