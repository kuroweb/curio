import type { Article, DailyPick } from '../api/types'

export function withRead(articles: Article[], id: number, read: boolean): Article[] {
  return articles.map((article) => (article.id === id ? { ...article, read } : article))
}

export function withReadInDailyPick(pick: DailyPick, id: number, read: boolean): DailyPick {
  const { articles, edition } = pick
  return {
    ...pick,
    articles: withRead(articles, id, read),
    edition: edition && {
      ...edition,
      topics: edition.topics.map((topic) => ({
        ...topic,
        articles: withRead(topic.articles, id, read),
      })),
      droppedArticles: withRead(edition.droppedArticles, id, read),
    },
  }
}
