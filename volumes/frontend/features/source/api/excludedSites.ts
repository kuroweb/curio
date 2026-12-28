import { http } from '@/lib/http-client'

import type { ExcludedSite, ExcludedSiteDeletionPreview, ExcludedSiteList } from './types'

const PATH = '/api/v1/source/excluded_sites'

export async function fetchExcludedSites(signal: AbortSignal): Promise<ExcludedSite[]> {
  const { data, error } = await http<ExcludedSiteList>(PATH, { signal })
  if (error) throw new Error(error.message)
  return data.excludedSites
}

export async function fetchExcludedSiteDeletionPreview(
  domain: string,
): Promise<ExcludedSiteDeletionPreview> {
  const { data, error } = await http<ExcludedSiteDeletionPreview>(`${PATH}/deletion_preview`, {
    query: { domain },
  })
  if (error) throw new Error(error.message)
  return data
}

export async function createExcludedSite(domain: string): Promise<ExcludedSite> {
  const { data, error } = await http<ExcludedSite>(PATH, { method: 'POST', body: { domain } })
  if (error) throw new Error(error.message)
  return data
}

export async function deleteExcludedSite(id: number): Promise<void> {
  const { error } = await http<null>(`${PATH}/${id}`, { method: 'DELETE' })
  if (error && error.code !== 404) throw new Error(error.message)
}
