'use client'

import { useCallback } from 'react'

import { Box } from '@mantine/core'
import { notFound } from 'next/navigation'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { LinkButton } from '@/components/ui/LinkButton'
import { formatDay } from '@/lib/format'
import { usePolledData } from '@/lib/usePolledData'

import { fetchDeepDive } from '../api/deepDives'
import { withChange } from '../lib/change'
import { EDITION_PATH } from '../lib/path'

import { DeepDiveSkeleton } from './DeepDiveSkeleton'
import { DeepDiveView } from './DeepDiveView'

import type { ChangeArticle } from '../lib/change'

const REFRESH_INTERVAL_MS = 60_000

interface Props {
  date: string
  topicId: string
}

export function DeepDivePanel({ date, topicId }: Props) {
  // 読み込み中と、深掘りがないことを見分けられるよう、包んで持つ。
  const load = useCallback(
    async (signal: AbortSignal) => ({ deepDive: await fetchDeepDive(date, topicId, signal) }),
    [date, topicId],
  )
  const { data, error, refresh, update } = usePolledData(
    load,
    REFRESH_INTERVAL_MS,
    `deep-dive-${date}-${topicId}`,
  )
  if (data?.deepDive === null) notFound()

  const changeArticle: ChangeArticle = (id, change) =>
    update(({ deepDive }) => {
      if (deepDive === null) return { deepDive }
      const { topic } = deepDive
      const articles = withChange(topic.articles, id, change)
      return { deepDive: { ...deepDive, topic: { ...topic, articles } } }
    })

  return (
    <Box maw={720} mx='auto'>
      <LinkButton
        href={`${EDITION_PATH}/${date}`}
        variant='default'
        size='sm'
        mb='lg'
        leftSection={<span aria-hidden='true'>←</span>}
      >
        {formatDay(date)}の紙面
      </LinkButton>
      {error !== null && (
        <ErrorAlert message={`話題を読み込めません: ${error}`} onRetry={() => void refresh()} />
      )}
      {data === null && error === null && <DeepDiveSkeleton />}
      {data?.deepDive && <DeepDiveView deepDive={data.deepDive} onChange={changeArticle} />}
    </Box>
  )
}
