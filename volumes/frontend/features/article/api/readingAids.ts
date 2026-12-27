import { http } from '@/lib/http-client'

import type { ArticleDetailedDigest, ArticleTranslation } from './types'

const PATH = '/api/v1/article/articles'

async function send<T>(
  path: string,
  config: { method?: 'POST'; signal?: AbortSignal },
): Promise<T> {
  const { data, error } = await http<T>(path, config)
  if (error) throw new Error(error.message)
  return data
}

export function fetchTranslation(
  articleId: number,
  signal: AbortSignal,
): Promise<ArticleTranslation> {
  return send(`${PATH}/${articleId}/translation`, { signal })
}

export function requestTranslation(articleId: number): Promise<ArticleTranslation> {
  return send(`${PATH}/${articleId}/translation`, { method: 'POST' })
}

export function fetchDetailedDigest(
  articleId: number,
  signal: AbortSignal,
): Promise<ArticleDetailedDigest> {
  return send(`${PATH}/${articleId}/detailed_digest`, { signal })
}

export function requestDetailedDigest(articleId: number): Promise<ArticleDetailedDigest> {
  return send(`${PATH}/${articleId}/detailed_digest`, { method: 'POST' })
}
