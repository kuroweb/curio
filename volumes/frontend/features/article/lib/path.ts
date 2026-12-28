export const ARTICLE_PATH = '/article'
export const EDITION_PATH = '/article/edition'

export function articlePath(id: number): string {
  return `${ARTICLE_PATH}/${id}`
}
