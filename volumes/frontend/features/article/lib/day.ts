import { formatDay, localDay } from '@/lib/format'

import type { Article } from '../api/types'

interface Day {
  // 「2026-12-28」の形
  day: string
  articles: Article[]
}

export function groupByDay(articles: Article[]): Day[] {
  const days: Day[] = []
  for (const article of articles) {
    const day = localDay(new Date(article.postedAt))
    const last = days.at(-1)
    if (last?.day === day) last.articles.push(article)
    else days.push({ day, articles: [article] })
  }
  return days
}

function relativeDay(day: string): '今日' | '昨日' | null {
  const now = new Date()
  if (day === localDay(now)) return '今日'
  const yesterday = new Date(now.getFullYear(), now.getMonth(), now.getDate() - 1)
  return day === localDay(yesterday) ? '昨日' : null
}

export function dayLabel(day: string): string {
  return [relativeDay(day), formatDay(day)].filter(Boolean).join(' ')
}

// 日付しか示さない情報源の記事は、UTC の0時で保存されている。
export function hasTime(postedAt: string): boolean {
  return new Date(postedAt).getTime() % 86_400_000 !== 0
}
