import { http } from '@/lib/http-client'

import type { ArticleList, ArticleQuery } from './types'

export async function fetchArticles(
  query: ArticleQuery,
  signal: AbortSignal,
): Promise<ArticleList> {
  const { data, error } = await http<ArticleList>('/api/v1/article/articles', { query, signal })
  if (error) throw new Error(error.message)
  return data
}
