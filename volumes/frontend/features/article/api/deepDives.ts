import { http } from '@/lib/http-client'

import type { DeepDive } from './types'

export async function fetchDeepDive(
  date: string,
  topicId: string,
  signal: AbortSignal,
): Promise<DeepDive | null> {
  const { data, error } = await http<DeepDive>(
    `/api/v1/article/editions/${date}/topics/${topicId}/deep_dive`,
    { signal },
  )
  if (error?.code === 404) return null
  if (error) throw new Error(error.message)
  return data
}
