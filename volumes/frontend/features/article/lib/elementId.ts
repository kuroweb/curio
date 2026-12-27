import type { Article, EditionSummary } from '../api/types'

export function articleElementId({ id }: Article): string {
  return `article-${id}`
}

export function editionElementId({ issuedOn }: EditionSummary): string {
  return `edition-${issuedOn}`
}
