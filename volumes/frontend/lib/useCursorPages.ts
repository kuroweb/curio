import { useCallback, useEffect, useRef, useState } from 'react'

import { errorMessage } from './format'

interface CursorPage<T> {
  items: T[]
  nextCursor: string | null
}

export function useCursorPages<T>(
  fetchPage: (cursor: string | undefined, signal: AbortSignal) => Promise<CursorPage<T>>,
  elementId: (item: T) => string,
) {
  const [items, setItems] = useState<T[] | null>(null)
  const [nextCursor, setNextCursor] = useState<string | null>(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [firstAddedId, setFirstAddedId] = useState<string | null>(null)
  const controllerRef = useRef<AbortController | null>(null)

  const load = useCallback(
    async (cursor?: string, shown: T[] = []) => {
      controllerRef.current?.abort()
      const controller = new AbortController()
      controllerRef.current = controller
      setLoading(true)
      setError(null)
      try {
        const page = await fetchPage(cursor, controller.signal)
        if (controller.signal.aborted) return
        const shownIds = new Set(shown.map(elementId))
        const added = page.items.filter((item) => !shownIds.has(elementId(item)))
        setItems((current) => [...(current ?? []), ...added])
        setNextCursor(page.nextCursor)
        if (cursor !== undefined) setFirstAddedId(added[0] ? elementId(added[0]) : null)
      } catch (error) {
        if (!controller.signal.aborted) setError(errorMessage(error))
      }
      if (!controller.signal.aborted) setLoading(false)
    },
    [fetchPage, elementId],
  )

  useEffect(() => {
    void load()
    return () => controllerRef.current?.abort()
  }, [load])

  // 続きを読み込むボタンは足した項目の下へ動くので、キーボードの位置を足した項目の先頭に合わせる。
  useEffect(() => {
    if (firstAddedId === null) return
    document.getElementById(firstAddedId)?.focus({ preventScroll: true })
  }, [firstAddedId])

  const reload = () => void load()
  const loadMore = () => {
    if (!loading && items !== null && nextCursor !== null) void load(nextCursor, items)
  }
  const update = (change: (current: T[]) => T[]) =>
    setItems((current) => current && change(current))

  return { items, hasMore: nextCursor !== null, loading, error, reload, loadMore, update }
}
