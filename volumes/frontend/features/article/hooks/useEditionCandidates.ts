import { useCallback, useEffect, useRef, useState } from 'react'

import { errorMessage } from '@/lib/format'

import { fetchEditionCandidates } from '../api/editions'
import { withChange } from '../lib/change'

import type { EditionCandidateList } from '../api/types'
import type { ArticleChange } from '../lib/change'

export type EditionCandidatesState =
  | { phase: 'idle' }
  | { phase: 'loading' }
  | { phase: 'failed'; message: string }
  | { phase: 'done'; candidates: EditionCandidateList }

export function useEditionCandidates() {
  const [state, setState] = useState<EditionCandidatesState>({ phase: 'idle' })
  const controllerRef = useRef<AbortController | null>(null)

  useEffect(() => () => controllerRef.current?.abort(), [])

  const load = useCallback(async (date: string) => {
    controllerRef.current?.abort()
    const controller = new AbortController()
    controllerRef.current = controller

    setState({ phase: 'loading' })
    try {
      const candidates = await fetchEditionCandidates(date, controller.signal)
      if (!controller.signal.aborted) setState({ phase: 'done', candidates })
    } catch (error) {
      if (!controller.signal.aborted) setState({ phase: 'failed', message: errorMessage(error) })
    }
  }, [])

  const clear = useCallback(() => {
    controllerRef.current?.abort()
    setState({ phase: 'idle' })
  }, [])

  const update = useCallback((id: number, change: ArticleChange) => {
    setState((current) => {
      if (current.phase !== 'done') return current
      const articles = withChange(current.candidates.articles, id, change)
      return { ...current, candidates: { ...current.candidates, articles } }
    })
  }, [])

  return { state, load, clear, update }
}
