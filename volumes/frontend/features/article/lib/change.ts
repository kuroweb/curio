import type { Article, Edition } from '../api/types'

export type ArticleChange = Partial<Pick<Article, 'read' | 'saved'>>
export type ChangeArticle = (id: number, change: ArticleChange) => void

const latestChanges = new Map<number, ArticleChange>()

export function rememberChange(id: number, change: ArticleChange) {
  latestChanges.set(id, { ...latestChanges.get(id), ...change })
}

// 戻った一覧と紙面に、記事を読む画面での操作を反映する。
export function withLatestChange(article: Article): Article {
  return { ...article, ...latestChanges.get(article.id) }
}

export function withChange(articles: Article[], id: number, change: ArticleChange): Article[] {
  return articles.map((article) => (article.id === id ? { ...article, ...change } : article))
}

export function withLatestChangesInEdition(edition: Edition): Edition {
  return {
    ...edition,
    topics: edition.topics.map((topic) => ({
      ...topic,
      articles: topic.articles.map(withLatestChange),
    })),
  }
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
