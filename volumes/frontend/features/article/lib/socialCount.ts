import type { ArticleSocialCountKind } from '../api/types'

export const SOCIAL_COUNT_LABELS: Record<
  ArticleSocialCountKind,
  { service: string; name: string }
> = {
  zenn_like: { service: 'Zenn', name: 'Zennのいいね' },
  qiita_like: { service: 'Qiita', name: 'Qiitaのいいね' },
  hatena_bookmark: { service: 'はてブ', name: 'はてなブックマーク' },
  hacker_news_point: { service: 'HN', name: 'Hacker Newsのポイント' },
}
