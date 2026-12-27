import { http } from '@/lib/http-client'

import type { SavedArticleList, SavedArticleQuery } from './types'

const PATH = '/api/v1/article/saved_articles'

export async function fetchSavedArticles(
  query: SavedArticleQuery,
  signal: AbortSignal,
): Promise<SavedArticleList> {
  const { data, error } = await http<SavedArticleList>(PATH, { query, signal })
  if (error) throw new Error(error.message)
  return data
}

export async function saveArticle(id: number): Promise<void> {
  const { error } = await http(`${PATH}/${id}`, { method: 'PUT' })
  if (error) throw new Error(error.message)
}

export async function unsaveArticle(id: number): Promise<void> {
  const { error } = await http(`${PATH}/${id}`, { method: 'DELETE' })
  if (error) throw new Error(error.message)
}
