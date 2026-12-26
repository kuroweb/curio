import { http } from '@/lib/http-client'

import type { DailyPick } from './types'

export async function fetchDailyPick(signal: AbortSignal): Promise<DailyPick> {
  const { data, error } = await http<DailyPick>('/api/v1/article/daily_pick', { signal })
  if (error) throw new Error(error.message)
  return data
}
