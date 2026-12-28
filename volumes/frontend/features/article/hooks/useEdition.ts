import { useCallback } from 'react'

import { usePolledData } from '@/lib/usePolledData'

import { withChangeInEdition, withLatestChangesInEdition } from '../lib/change'

import type { Edition } from '../api/types'
import type { ChangeArticle } from '../lib/change'

const REFRESH_INTERVAL_MS = 60_000

interface EditionData {
  edition: Edition | null
}

function withLatestChanges({ edition }: EditionData): EditionData {
  return { edition: edition && withLatestChangesInEdition(edition) }
}

export function useEdition(
  name: string,
  fetchEdition: (signal: AbortSignal) => Promise<Edition | null>,
) {
  // 読み込み中と、紙面がないことを見分けられるよう、包んで持つ。
  const load = useCallback(
    async (signal: AbortSignal) => ({ edition: await fetchEdition(signal) }),
    [fetchEdition],
  )
  const { data, error, refresh, update } = usePolledData(
    load,
    REFRESH_INTERVAL_MS,
    name,
    withLatestChanges,
  )

  const changeArticle: ChangeArticle = (id, change) =>
    update(({ edition }) => ({ edition: edition && withChangeInEdition(edition, id, change) }))

  return { data, error, refresh, changeArticle }
}
