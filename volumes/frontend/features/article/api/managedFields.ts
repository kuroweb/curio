import { http } from '@/lib/http-client'

import type { Field, ManagedField, ManagedFieldList, UpdateFieldRequest } from './types'

const PATH = '/api/v1/article/managed_fields'

export async function fetchManagedFields(signal: AbortSignal): Promise<ManagedField[]> {
  const { data, error } = await http<ManagedFieldList>(PATH, { signal })
  if (error) throw new Error(error.message)
  return data.fields
}

export async function createField(name: string): Promise<Field> {
  const { data, error } = await http<Field>(PATH, { method: 'POST', body: { name } })
  if (error) throw new Error(error.message)
  return data
}

export async function updateField(id: number, body: UpdateFieldRequest): Promise<Field> {
  const { data, error } = await http<Field>(`${PATH}/${id}`, { method: 'PATCH', body })
  if (error) throw new Error(error.message)
  return data
}
