import { http } from '@/lib/http-client'

import type { Tab, TabInput, TabList } from './types'

const PATH = '/api/v1/article/tabs'

export async function fetchTabs(signal: AbortSignal): Promise<Tab[]> {
  const { data, error } = await http<TabList>(PATH, { signal })
  if (error) throw new Error(error.message)
  return data.tabs
}

export async function updateTabs(tabs: TabInput[]): Promise<Tab[]> {
  const { data, error } = await http<TabList>(PATH, { method: 'PUT', body: { tabs } })
  if (error) throw new Error(error.message)
  return data.tabs
}
