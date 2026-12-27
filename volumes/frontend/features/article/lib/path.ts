export const ARTICLE_PATH = '/article'
export const EDITION_PATH = '/article/edition'

export function deepDivePath(date: string, topicId: number): string {
  return `${EDITION_PATH}/${date}/topic/${topicId}`
}
