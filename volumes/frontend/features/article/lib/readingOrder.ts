import { withLatestChange } from './change'

import type { EditionTopic } from '../api/types'

let openedTopics: EditionTopic[] = []

export function recordReadingOrder(topics: EditionTopic[]) {
  openedTopics = topics
}

// 紙面から開いた記事のときだけ返す。直接開いたときと再読み込みしたときは、紙面が分からないとみなす。
export function findNextTopic(
  articleId: number,
): { topic: EditionTopic; topics: EditionTopic[] } | null {
  const current = openedTopics.findIndex(({ articles }) =>
    articles.some((article) => article.id === articleId),
  )
  if (current === -1) return null
  const rest = openedTopics.slice(current + 1)
  const topic = rest.find(({ articles }) => !withLatestChange(articles[0]).read)
  return topic ? { topic, topics: openedTopics } : null
}
