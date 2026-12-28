import { act, renderHook } from '@testing-library/react'
import { afterEach, describe, expect, it, vi } from 'vitest'

import { useToday } from '@/features/article/hooks/useToday'

describe('useToday', () => {
  afterEach(() => {
    vi.useRealTimers()
  })

  it('開いたまま日本時間の日付が変わると、新しい日付を返すこと', () => {
    vi.useFakeTimers({ now: new Date('2025-12-31T14:59:00Z') })
    const { result } = renderHook(() => useToday())
    expect(result.current).toBe('2025-12-31')

    act(() => vi.advanceTimersByTime(60_000))

    expect(result.current).toBe('2026-01-01')
  })
})
