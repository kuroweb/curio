import { http } from '@/lib/http-client'

import type { CreateSourceRequest, Source, SourceList, UpdateSourceRequest } from './types'

const PATH = '/api/v1/source/sources'

export async function fetchSources(signal: AbortSignal): Promise<Source[]> {
  const { data, error } = await http<SourceList>(PATH, { signal })
  if (error) throw new Error(error.message)
  return data.sources
}

export async function fetchSource(id: number, signal: AbortSignal): Promise<Source> {
  const { data, error } = await http<Source>(`${PATH}/${id}`, { signal })
  if (error) throw new Error(error.message)
  return data
}

export async function createSource(body: CreateSourceRequest): Promise<Source> {
  const { data, error } = await http<Source>(PATH, { method: 'POST', body })
  if (error) throw new Error(error.message)
  return data
}

export async function updateSource(id: number, body: UpdateSourceRequest): Promise<Source> {
  const { data, error } = await http<Source>(`${PATH}/${id}`, { method: 'PATCH', body })
  if (error) throw new Error(error.message)
  return data
}

export async function requestSourceFetch(id: number): Promise<Source> {
  const { data, error } = await http<Source>(`${PATH}/${id}/fetch`, { method: 'POST' })
  if (error) throw new Error(error.message)
  return data
}
