import { http } from '@/lib/http-client'

import type { TrialFetch } from './types'

const PATH = '/api/v1/source/trial_fetches'

export async function createTrialFetch(url: string, signal: AbortSignal): Promise<TrialFetch> {
  const { data, error } = await http<TrialFetch>(PATH, { method: 'POST', body: { url }, signal })
  if (error) throw new Error(error.message)
  return data
}

export async function fetchTrialFetch(id: number, signal: AbortSignal): Promise<TrialFetch> {
  const { data, error } = await http<TrialFetch>(`${PATH}/${id}`, { signal })
  if (error) throw new Error(error.message)
  return data
}
