import { http } from '@/lib/http-client'

import type { Field, FieldList } from './types'

export async function fetchFields(signal: AbortSignal): Promise<Field[]> {
  const { data, error } = await http<FieldList>('/api/v1/article/fields', { signal })
  if (error) throw new Error(error.message)
  return data.fields
}
