import type { Article, Edition } from '../api/types'

export type ArticleChange = Partial<Pick<Article, 'read' | 'saved'>>
export type ChangeArticle = (id: number, change: ArticleChange) => void

export function withChange(articles: Article[], id: number, change: ArticleChange): Article[] {
  return articles.map((article) => (article.id === id ? { ...article, ...change } : article))
}

export function withChangeInEdition(edition: Edition, id: number, change: ArticleChange): Edition {
  return {
    ...edition,
    topics: edition.topics.map((topic) => ({
      ...topic,
      articles: withChange(topic.articles, id, change),
    })),
  }
}
