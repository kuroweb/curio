import { describe, expect, it } from 'vitest'

import { formatMonth, groupByMonth } from '@/features/article/lib/month'

describe('groupByMonth', () => {
  it('並びを保ったまま、月ごとに分けること', () => {
    const editions = ['2027-01-02', '2027-01-01', '2026-12-31'].map((issuedOn) => ({ issuedOn }))

    expect(groupByMonth(editions)).toEqual([
      { month: '2027-01', editions: [{ issuedOn: '2027-01-02' }, { issuedOn: '2027-01-01' }] },
      { month: '2026-12', editions: [{ issuedOn: '2026-12-31' }] },
    ])
  })

  it('紙面がなければ、月もないこと', () => {
    expect(groupByMonth([])).toEqual([])
  })
})

describe('formatMonth', () => {
  it('年と月を出すこと', () => {
    expect(formatMonth('2026-12')).toBe('2026年12月')
  })
})
