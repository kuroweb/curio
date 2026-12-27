import { useCallback, useEffect, useRef, useState } from 'react'

import { errorMessage } from '@/lib/format'

import { createTrialFetch, fetchTrialFetch } from '../api/trialFetches'

import type { CreateTrialFetchRequest, TrialFetch } from '../api/types'

const POLL_INTERVAL_MS = 1_000
const WAIT_LIMIT_MS = 90_000

export type TrialFetchState =
  | { phase: 'idle' | 'running' }
  | { phase: 'failed'; message: string }
  | { phase: 'done'; result: TrialFetch }

export function useTrialFetch() {
  const [state, setState] = useState<TrialFetchState>({ phase: 'idle' })
  const controllerRef = useRef<AbortController | null>(null)

  useEffect(() => () => controllerRef.current?.abort(), [])

  const start = useCallback(async (target: CreateTrialFetchRequest) => {
    controllerRef.current?.abort()
    const controller = new AbortController()
    controllerRef.current = controller
    const { signal } = controller

    setState({ phase: 'running' })
    try {
      const result = await waitForResult(target, signal)
      if (signal.aborted) return
      setState(
        result.error === null
          ? { phase: 'done', result }
          : { phase: 'failed', message: result.error },
      )
    } catch (error) {
      if (!signal.aborted) setState({ phase: 'failed', message: errorMessage(error) })
    }
  }, [])

  return { state, start }
}

async function waitForResult(
  target: CreateTrialFetchRequest,
  signal: AbortSignal,
): Promise<TrialFetch> {
  const deadline = Date.now() + WAIT_LIMIT_MS
  let trialFetch = await createTrialFetch(target, signal)
  while (trialFetch.finishedAt === null && !signal.aborted) {
    if (Date.now() > deadline) {
      throw new Error('時間内に終わりませんでした。worker が動いているか確かめてください')
    }
    await new Promise((resolve) => setTimeout(resolve, POLL_INTERVAL_MS))
    if (!signal.aborted) trialFetch = await fetchTrialFetch(trialFetch.id, signal)
  }
  return trialFetch
}
