import { afterEach, describe, expect, it, vi } from 'vitest'

import { formatDay } from '@/lib/format'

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
