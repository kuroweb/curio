import type { FetchMethod, Source } from '../api/types'

export const FETCH_METHOD_LABELS: Record<FetchMethod, string> = {
  rss: 'RSS・Atom',
  hacker_news: 'Hacker News',
}

export function formatInterval(minutes: number | null): string {
  if (minutes === null) return '自動'
  return minutes % 60 === 0 ? `${minutes / 60}時間` : `${minutes}分`
}

export function formatTarget(source: Source): string {
  if (source.fetchMethod === 'rss') return source.url
  const query = source.searchQuery === null ? 'すべての投稿' : `検索語: ${source.searchQuery}`
  return `${query}、${source.minPoints}ポイント以上`
}
