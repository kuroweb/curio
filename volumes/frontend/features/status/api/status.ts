import { http } from '@/lib/http-client'

import type { Status } from './types'

export async function fetchStatus(signal: AbortSignal): Promise<Status> {
  // DB に接続できないときは、同じ形の本文が 503 で返る。
  const { data, error } = await http<Status>('/api/v1/status', { signal, dataStatuses: [503] })
  if (error) throw new Error(`稼働状況の取得に失敗しました: ${error.message}`)
  return data
}
