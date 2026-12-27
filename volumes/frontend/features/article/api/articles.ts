import { http } from '@/lib/http-client'

import type { ArticleDetail, ArticleList, ArticleQuery } from './types'

const PATH = '/api/v1/article/articles'

export async function fetchArticles(
  query: ArticleQuery,
  signal: AbortSignal,
): Promise<ArticleList> {
  const { data, error } = await http<ArticleList>(PATH, { query, signal })
  if (error) throw new Error(error.message)
  return data
}

export async function fetchArticle(id: string, signal: AbortSignal): Promise<ArticleDetail | null> {
  const { data, error } = await http<ArticleDetail>(`${PATH}/${id}`, { signal })
  if (error?.code === 404) return null
  if (error) throw new Error(error.message)
  return data
}
