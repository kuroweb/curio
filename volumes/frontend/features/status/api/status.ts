import type { components } from '@/types/api-schema'

export type Status = components['schemas']['Status.Status']

export async function fetchStatus(signal: AbortSignal): Promise<Status> {
  const response = await fetch('/api/status', { cache: 'no-store', signal })
  // DB に接続できないときは、同じ形の本文が 503 で返る。
  if (!response.ok && response.status !== 503) {
    throw new Error(`稼働状況の取得に失敗しました: ${response.status}`)
  }
  return (await response.json()) as Status
}
