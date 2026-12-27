import type { Article, LatestEdition } from '../api/types'

export function withRead(articles: Article[], id: number, read: boolean): Article[] {
  return articles.map((article) => (article.id === id ? { ...article, read } : article))
}

export function withReadInEdition(
  { edition }: LatestEdition,
  id: number,
  read: boolean,
): LatestEdition {
  return {
    edition: edition && {
      ...edition,
      topics: edition.topics.map((topic) => ({
        ...topic,
        articles: withRead(topic.articles, id, read),
      })),
    },
  }
}
