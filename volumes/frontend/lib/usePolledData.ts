import { useCallback, useEffect, useRef, useState } from 'react'

import { errorMessage } from './format'
import { readSnapshot, useSnapshot } from './returnPosition'

// name を渡すと、ブラウザの履歴で戻ったときに、前に見ていた内容から始める。
export function usePolledData<T>(
  load: (signal: AbortSignal) => Promise<T>,
  intervalMs: number,
  name?: string,
  onRestore: (data: T) => T = (data) => data,
) {
  const [data, setData] = useState<T | null>(() => {
    const restored = name === undefined ? null : readSnapshot<T>(name)
    return restored && onRestore(restored)
  })
  useSnapshot(name, data)
  const [error, setError] = useState<string | null>(null)
  const controllerRef = useRef<AbortController | null>(null)

  const latestRef = useRef<Promise<void> | null>(null)

  const refresh = useCallback(() => {
    controllerRef.current?.abort()
    const controller = new AbortController()
    controllerRef.current = controller
    const run = async () => {
      try {
        const next = await load(controller.signal)
        if (!controller.signal.aborted) {
          setData(next)
          setError(null)
        }
      } catch (error) {
        if (!controller.signal.aborted) setError(errorMessage(error))
      }
      // 後から始めた読み込みに替わったら、その終わりまでを、読み込み中とする。
      if (controllerRef.current !== controller) await latestRef.current
    }
    latestRef.current = run()
    return latestRef.current
  }, [load])

  // 操作の前に始めた読み込みが、操作の結果を古い内容で上書きするのを防ぐ。
  const update = useCallback((change: (current: T) => T) => {
    controllerRef.current?.abort()
    setData((current) => (current === null ? current : change(current)))
  }, [])

  useEffect(() => {
    const refreshIfVisible = () => {
      if (document.visibilityState === 'visible') void refresh()
    }

    void refresh()
    const timer = setInterval(refreshIfVisible, intervalMs)
    document.addEventListener('visibilitychange', refreshIfVisible)
    return () => {
      clearInterval(timer)
      document.removeEventListener('visibilitychange', refreshIfVisible)
      controllerRef.current?.abort()
    }
  }, [refresh, intervalMs])

  return { data, error, refresh, update }
}
