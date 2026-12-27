import type { Article } from '../api/types'

export function articleTitle({ title, digest }: Article): string {
  return digest?.title ?? title
}
