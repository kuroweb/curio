import { http } from '@/lib/http-client'

import type {
  Edition,
  EditionCandidateList,
  EditionList,
  EditionQuery,
  LatestEdition,
} from './types'

const PATH = '/api/v1/article/editions'

export async function fetchEditions(
  query: EditionQuery,
  signal: AbortSignal,
): Promise<EditionList> {
  const { data, error } = await http<EditionList>(PATH, { query, signal })
  if (error) throw new Error(error.message)
  return data
}

export async function fetchLatestEdition(signal: AbortSignal): Promise<Edition | null> {
  const { data, error } = await http<LatestEdition>(`${PATH}/latest`, { signal })
  if (error) throw new Error(error.message)
  return data.edition
}

export async function fetchEdition(date: string, signal: AbortSignal): Promise<Edition | null> {
  const { data, error } = await http<Edition>(`${PATH}/${date}`, { signal })
  if (error?.code === 404) return null
  if (error) throw new Error(error.message)
  return data
}

export async function fetchEditionCandidates(
  date: string,
  signal: AbortSignal,
): Promise<EditionCandidateList> {
  const { data, error } = await http<EditionCandidateList>(`${PATH}/${date}/candidates`, { signal })
  if (error) throw new Error(error.message)
  return data
}
