import { http } from '@/lib/http-client'

import type { OpmlImport } from './types'

export async function createOpmlImport(opml: string): Promise<OpmlImport> {
  const { data, error } = await http<OpmlImport>('/api/v1/source/opml_imports', {
    method: 'POST',
    body: { opml },
  })
  if (error) throw new Error(error.message)
  return data
}
