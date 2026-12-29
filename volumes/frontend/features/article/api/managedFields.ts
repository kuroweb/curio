import { http } from '@/lib/http-client'

import type { ManagedField, ManagedFieldList } from './types'

const PATH = '/api/v1/article/managed_fields'

export async function fetchManagedFields(signal: AbortSignal): Promise<ManagedField[]> {
  const { data, error } = await http<ManagedFieldList>(PATH, { signal })
  if (error) throw new Error(error.message)
  return data.fields
}

export async function renameField(id: number, name: string): Promise<void> {
  const { error } = await http<null>(`${PATH}/${id}`, { method: 'PATCH', body: { name } })
  if (error) throw new Error(error.message)
}

export async function mergeField(id: number, intoId: number): Promise<void> {
  const { error } = await http<null>(`${PATH}/${id}/merge`, { method: 'POST', body: { intoId } })
  if (error) throw new Error(error.message)
}

export async function excludeField(id: number): Promise<void> {
  const { error } = await http<null>(`${PATH}/${id}/exclusion`, { method: 'PUT' })
  if (error) throw new Error(error.message)
}

export async function restoreField(id: number): Promise<void> {
  const { error } = await http<null>(`${PATH}/${id}/exclusion`, { method: 'DELETE' })
  if (error) throw new Error(error.message)
}
