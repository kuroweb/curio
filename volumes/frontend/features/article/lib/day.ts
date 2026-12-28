import { dayInJapan, formatDay } from '@/lib/format'

import type { Article } from '../api/types'

const DAY_MS = 86_400_000

interface Day {
  // 「2026-12-28」の形
  day: string
  articles: Article[]
}

export function groupByDay(articles: Article[]): Day[] {
  const days: Day[] = []
  for (const article of articles) {
    const day = dayInJapan(new Date(article.postedAt))
    const last = days.at(-1)
    if (last?.day === day) last.articles.push(article)
    else days.push({ day, articles: [article] })
  }
  return days
}

function previousDay(day: string): string {
  return new Date(Date.parse(day) - DAY_MS).toISOString().slice(0, 10)
}

export function dayLabel(day: string, today: string): string {
  if (day === today) return `今日 ${formatDay(day)}`
  if (day === previousDay(today)) return `昨日 ${formatDay(day)}`
  return formatDay(day)
}

// 日付しか示さない情報源の記事は、UTC の0時で保存されている。
export function hasTime(postedAt: string): boolean {
  return new Date(postedAt).getTime() % DAY_MS !== 0
}
