import { afterEach, describe, expect, it, vi } from 'vitest'

import { formatDate, formatDateTime, formatDay, formatTime } from '@/lib/format'

describe('formatDay', () => {
  afterEach(() => {
    vi.useRealTimers()
  })

  it.each([
    ['2025-12-31T14:59:59Z', '12月31日(水)', '2026年1月1日(木)'],
    ['2025-12-31T15:00:00Z', '2025年12月31日(水)', '1月1日(木)'],
  ])('%s では、日本時間の今年でない日付にだけ年を付けること', (now, lastDay, firstDay) => {
    vi.useFakeTimers({ now: new Date(now) })

    expect(formatDay('2025-12-31')).toBe(lastDay)
    expect(formatDay('2026-01-01')).toBe(firstDay)
  })
})

describe('日時の表示', () => {
  afterEach(() => {
    vi.useRealTimers()
  })

  it('日付、時刻、日時のどれも日本時間で出し、今年でない日付にだけ年を付けること', () => {
    vi.useFakeTimers({ now: new Date('2026-06-01T00:00:00Z') })

    expect(formatDate('2025-12-31T14:59:00Z')).toBe('2025年12月31日')
    expect(formatDate('2025-12-31T15:00:00Z')).toBe('1月1日')
    expect(formatTime('2025-12-31T15:05:00Z')).toBe('0:05')
    expect(formatDateTime('2025-12-31T15:05:00Z')).toBe('2026/01/01 0:05')
  })
})
