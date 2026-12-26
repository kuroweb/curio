'use client'

import { useCallback, useEffect, useState } from 'react'

import { notFound } from 'next/navigation'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { errorMessage } from '@/lib/format'

import { fetchSource } from '../api/sources'

import { SourceForm } from './SourceForm'

import type { Source } from '../api/types'

export function SourceEditor({ id }: { id: number }) {
  const [source, setSource] = useState<Source | 'loading' | 'missing'>('loading')
  const [error, setError] = useState<string | null>(null)

  const load = useCallback(
    async (signal: AbortSignal) => {
      try {
        const next = await fetchSource(id, signal)
        if (signal.aborted) return
        setSource(next ?? 'missing')
        setError(null)
      } catch (error) {
        if (!signal.aborted) setError(errorMessage(error))
      }
    },
    [id],
  )

  useEffect(() => {
    const controller = new AbortController()
    void load(controller.signal)
    return () => controller.abort()
  }, [load])

  if (source === 'missing') notFound()
  if (error !== null) {
    return (
      <ErrorAlert
        message={`情報源を読み込めません: ${error}`}
        onRetry={() => void load(new AbortController().signal)}
      />
    )
  }
  if (source === 'loading') return <ListSkeleton />
  return <SourceForm source={source} />
}
