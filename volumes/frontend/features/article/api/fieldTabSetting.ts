import { http } from '@/lib/http-client'

import type { Field, FieldTabSetting } from './types'

const PATH = '/api/v1/article/field_tab_setting'

export async function fetchFieldTabs(signal: AbortSignal): Promise<Field[]> {
  const { data, error } = await http<FieldTabSetting>(PATH, { signal })
  if (error) throw new Error(error.message)
  return data.fields
}

export async function updateFieldTabs(fieldIds: number[]): Promise<Field[]> {
  const { data, error } = await http<FieldTabSetting>(PATH, { method: 'PUT', body: { fieldIds } })
  if (error) throw new Error(error.message)
  return data.fields
}
