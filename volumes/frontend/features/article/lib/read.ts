import type { Article } from '../api/types'

export function withRead(articles: Article[], id: number, read: boolean): Article[] {
  return articles.map((article) => (article.id === id ? { ...article, read } : article))
}
