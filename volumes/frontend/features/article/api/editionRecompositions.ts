import { http } from '@/lib/http-client'

import type { EditionRecompositionList } from './types'

const PATH = '/api/v1/article/edition_recompositions'

export async function fetchEditionRecompositions(
  signal: AbortSignal,
): Promise<EditionRecompositionList> {
  const { data, error } = await http<EditionRecompositionList>(PATH, { signal })
  if (error) throw new Error(error.message)
  return data
}

export async function createEditionRecomposition(issuedOn: string): Promise<void> {
  const { error } = await http(PATH, { method: 'POST', body: { issuedOn } })
  if (error) throw new Error(error.message)
}
