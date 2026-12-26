'use client'

import { useCallback, useEffect, useState } from 'react'

import { fetchSources } from '../api/sources'
import { errorMessage } from '../lib/format'

import { SourceItem } from './SourceItem'

import type { Source } from '../api/types'

const REFRESH_INTERVAL_MS = 5_000

export function SourceList() {
  const [sources, setSources] = useState<Source[] | null>(null)
  const [error, setError] = useState<string | null>(null)

  const refresh = useCallback(async (signal: AbortSignal) => {
    try {
      const next = await fetchSources(signal)
      if (signal.aborted) return
      setSources(next)
      setError(null)
    } catch (error) {
      if (!signal.aborted) setError(errorMessage(error))
    }
  }, [])

  useEffect(() => {
    const controller = new AbortController()
    void refresh(controller.signal)
    const timer = setInterval(() => void refresh(controller.signal), REFRESH_INTERVAL_MS)
    return () => {
      clearInterval(timer)
      controller.abort()
    }
  }, [refresh])

  const replace = (updated: Source) =>
    setSources(
      (current) =>
        current && current.map((source) => (source.id === updated.id ? updated : source)),
    )

  return (
    <>
      {error !== null && <p role='alert'>情報源を読み込めません: {error}</p>}
      {sources === null && error === null && <p>読み込み中</p>}
      {sources?.length === 0 && <p>情報源はまだ登録されていません</p>}
      {sources?.map((source) => (
        <SourceItem key={source.id} source={source} onChange={replace} />
      ))}
    </>
  )
}
