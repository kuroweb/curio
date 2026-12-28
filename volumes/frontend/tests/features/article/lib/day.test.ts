import { describe, expect, it } from 'vitest'

import { dayLabel, groupByDay, hasTime } from '@/features/article/lib/day'
import { formatDay } from '@/lib/format'

describe('groupByDay', () => {
  it('並びを保ったまま、日本時間の日ごとに分けること', () => {
    const articles = [
      '2026-01-01T15:00:00.000Z',
      '2026-01-01T14:59:59.000Z',
      '2025-12-31T15:00:00.000Z',
    ].map((postedAt) => ({ postedAt })) as Parameters<typeof groupByDay>[0]

    expect(groupByDay(articles)).toEqual([
      { day: '2026-01-02', articles: [articles[0]] },
      { day: '2026-01-01', articles: [articles[1], articles[2]] },
    ])
  })
})

describe('dayLabel', () => {
  it.each([
    ['2026-01-01', '今日 '],
    ['2025-12-31', '昨日 '],
    ['2025-12-30', ''],
  ])('%s の日付の前に「%s」を付けること', (day, prefix) => {
    expect(dayLabel(day, '2026-01-01')).toBe(`${prefix}${formatDay(day)}`)
  })
})

describe('hasTime', () => {
  it('UTC の0時ちょうどなら、時刻がないとみなすこと', () => {
    expect(hasTime('2026-01-02T00:00:00.000Z')).toBe(false)
    expect(hasTime('2026-01-02T00:00:01.000Z')).toBe(true)
  })
})
