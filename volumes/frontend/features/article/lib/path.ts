export const TODAY_PATH = '/'
export const ARTICLE_PATH = '/article'
export const EDITION_PATH = '/article/edition'

export function articleSearchPath(query: string): string {
  return `${ARTICLE_PATH}?${new URLSearchParams({ query })}`
}

export function articlePath(id: number): string {
  return `${ARTICLE_PATH}/${id}`
}
