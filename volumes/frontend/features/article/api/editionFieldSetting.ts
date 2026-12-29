import { http } from '@/lib/http-client'

import type { EditionFieldSetting } from './types'

const PATH = '/api/v1/article/edition_field_setting'

export async function fetchEditionFieldSetting(signal: AbortSignal): Promise<EditionFieldSetting> {
  const { data, error } = await http<EditionFieldSetting>(PATH, { signal })
  if (error) throw new Error(error.message)
  return data
}

export async function updateEditionFieldSetting(fields: string): Promise<EditionFieldSetting> {
  const { data, error } = await http<EditionFieldSetting>(PATH, { method: 'PUT', body: { fields } })
  if (error) throw new Error(error.message)
  return data
}
