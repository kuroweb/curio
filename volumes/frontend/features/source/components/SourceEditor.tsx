'use client'

import { useEffect, useState } from 'react'

import { fetchSource } from '../api/sources'
import { errorMessage } from '../lib/format'

import { SourceForm } from './SourceForm'

import type { Source } from '../api/types'

export function SourceEditor({ id }: { id: number }) {
  const [source, setSource] = useState<Source | null>(null)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    const controller = new AbortController()
    const load = async () => {
      try {
        const next = await fetchSource(id, controller.signal)
        if (!controller.signal.aborted) setSource(next)
      } catch (error) {
        if (!controller.signal.aborted) setError(errorMessage(error))
      }
    }

    void load()
    return () => controller.abort()
  }, [id])

  if (error !== null) return <p role='alert'>情報源を読み込めません: {error}</p>
  if (source === null) return <p>読み込み中</p>
  return <SourceForm source={source} />
}
