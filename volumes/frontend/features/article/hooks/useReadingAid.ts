import { useCallback, useState } from 'react'

import { errorMessage } from '@/lib/format'
import { usePolledData } from '@/lib/usePolledData'

import type { ArticleReadingAidStatus } from '../api/types'

const WRITING_INTERVAL_MS = 3_000
const IDLE_INTERVAL_MS = 60_000

function isWriting(status: ArticleReadingAidStatus | null | undefined): boolean {
  return status === 'queued' || status === 'running'
}

export function useReadingAid<T extends { status: ArticleReadingAidStatus | null }>(
  name: string,
  articleId: number,
  fetchAid: (articleId: number, signal: AbortSignal) => Promise<T>,
  requestAid: (articleId: number) => Promise<T>,
) {
  const [writing, setWriting] = useState(false)
  const [requesting, setRequesting] = useState(false)
  const [requestError, setRequestError] = useState<string | null>(null)
  const load = useCallback(
    (signal: AbortSignal) => fetchAid(articleId, signal),
    [articleId, fetchAid],
  )
  const { data, error, refresh, update } = usePolledData(
    load,
    writing ? WRITING_INTERVAL_MS : IDLE_INTERVAL_MS,
    name,
  )
  if (data !== null && isWriting(data.status) !== writing) setWriting(!writing)

  const request = async () => {
    setRequesting(true)
    setRequestError(null)
    try {
      const requested = await requestAid(articleId)
      update(() => requested)
    } catch (error) {
      setRequestError(errorMessage(error))
    } finally {
      setRequesting(false)
    }
  }

  return { data, error, refresh, requesting, requestError, request }
}
