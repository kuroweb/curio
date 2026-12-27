import { useCallback } from 'react'

import { usePolledData } from '@/lib/usePolledData'

import { withReadInEdition } from '../lib/read'

import type { Edition } from '../api/types'

const REFRESH_INTERVAL_MS = 60_000

export function useEdition(fetchEdition: (signal: AbortSignal) => Promise<Edition | null>) {
  // 読み込み中と、紙面がないことを見分けられるよう、包んで持つ。
  const load = useCallback(
    async (signal: AbortSignal) => ({ edition: await fetchEdition(signal) }),
    [fetchEdition],
  )
  const { data, error, refresh, update } = usePolledData(load, REFRESH_INTERVAL_MS)

  const changeRead = (id: number, read: boolean) =>
    update(({ edition }) => ({ edition: edition && withReadInEdition(edition, id, read) }))

  return { data, error, refresh, changeRead }
}
