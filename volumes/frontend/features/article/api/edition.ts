import { http } from '@/lib/http-client'

import type { LatestEdition } from './types'

export async function fetchLatestEdition(signal: AbortSignal): Promise<LatestEdition> {
  const { data, error } = await http<LatestEdition>('/api/v1/article/edition', { signal })
  if (error) throw new Error(error.message)
  return data
}
