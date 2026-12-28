import { http } from '@/lib/http-client'

import type { UnreadableSite, UnreadableSiteList } from './types'

export async function fetchUnreadableSites(signal: AbortSignal): Promise<UnreadableSite[]> {
  const { data, error } = await http<UnreadableSiteList>('/api/v1/source/unreadable_sites', {
    signal,
  })
  if (error) throw new Error(error.message)
  return data.unreadableSites
}
