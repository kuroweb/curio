import type { components } from '@/types/api-schema'

type Article = components['schemas']['Article.Article']
type EditionTopic = components['schemas']['Article.EditionTopic']
type Edition = components['schemas']['Article.Edition']

export function article(id: number, attributes: Partial<Article> = {}): Article {
  return {
    id,
    title: `記事${id}`,
    url: `https://example.com/${id}`,
    published_at: '2026-01-02T00:00:00.000Z',
    posted_at: '2026-01-02T00:00:00.000Z',
    excerpt: null,
    thumbnail_url: null,
    read: false,
    sources: [{ id: 1, name: 'Ruby' }],
    ...attributes,
  }
}

export function topic(
  id: number,
  articles: Article[],
  attributes: Partial<EditionTopic> = {},
): EditionTopic {
  return {
    id,
    section: 'main',
    headline: `見出し${id}`,
    summary: `要約${id}`,
    reason: `理由${id}`,
    articles,
    ...attributes,
  }
}

export function edition(attributes: Partial<Edition> = {}): Edition {
  return {
    candidate_count: 3,
    omitted_count: 0,
    topics: [],
    dropped_articles: [],
    ...attributes,
  }
}

export function apiError(message: string, code = 503) {
  return Response.json({ error: { code, message, details: [] } }, { status: code })
}
