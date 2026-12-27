import type { components } from '@/types/api-schema'

type Article = components['schemas']['Article.Article']
type ArticleDetail = components['schemas']['Article.ArticleDetail']
type EditionTopic = components['schemas']['Article.EditionTopic']
type Edition = components['schemas']['Article.Edition']
type DeepDive = components['schemas']['Article.DeepDive']

export function article(id: number, attributes: Partial<Article> = {}): Article {
  return {
    id,
    title: `記事${id}`,
    url: `https://example.com/${id}`,
    published_at: '2026-01-02T00:00:00.000Z',
    posted_at: '2026-01-02T00:00:00.000Z',
    excerpt: null,
    digest: null,
    kind: null,
    fields: [],
    thumbnail_url: null,
    read: false,
    saved: false,
    sources: [{ id: 1, name: 'Ruby' }],
    ...attributes,
  }
}

export function articleDetail(id: number, attributes: Partial<ArticleDetail> = {}): ArticleDetail {
  return { ...article(id), body: null, body_truncated: false, ...attributes }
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
    has_deep_dive: false,
    articles,
    ...attributes,
  }
}

export function edition(topics: EditionTopic[], attributes: Partial<Edition> = {}): Edition {
  return {
    issued_on: '2026-01-02',
    previous_issued_on: null,
    next_issued_on: null,
    topics,
    ...attributes,
  }
}

export function deepDive(editionTopic: EditionTopic, attributes: Partial<DeepDive> = {}): DeepDive {
  return {
    topic: { ...editionTopic, has_deep_dive: true },
    what_happened: [
      { text: '起きたこと', article_ids: editionTopic.articles.map((article) => article.id) },
    ],
    what_changes: [],
    who_is_affected: [],
    differences: [],
    ...attributes,
  }
}

export function apiError(message: string, code = 503) {
  return Response.json({ error: { code, message, details: [] } }, { status: code })
}
