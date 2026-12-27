'use client'

import { useCallback } from 'react'

import { notFound } from 'next/navigation'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { Notice } from '@/components/ui/Notice'
import { PageHeader } from '@/components/ui/PageHeader'
import { formatDay } from '@/lib/format'

import { fetchEdition } from '../api/editions'
import { useEdition } from '../hooks/useEdition'

import { EditionContent } from './EditionContent'
import { EditionNavigation } from './EditionNavigation'
import { EditionSkeleton } from './EditionSkeleton'

export function PastEditionPanel({ date }: { date: string }) {
  const load = useCallback((signal: AbortSignal) => fetchEdition(date, signal), [date])
  const { data, error, refresh, changeArticle } = useEdition(`edition-${date}`, load)
  if (data?.edition === null) notFound()

  return (
    <>
      <PageHeader title={`${formatDay(date)}の紙面`}>
        {data?.edition && <EditionNavigation edition={data.edition} label='前後の紙面' />}
      </PageHeader>
      {error !== null && (
        <ErrorAlert message={`紙面を読み込めません: ${error}`} onRetry={() => void refresh()} />
      )}
      {data === null && error === null && <EditionSkeleton />}
      {data?.edition && (
        <EditionContent
          edition={data.edition}
          noTopics={<Notice title='この日の話題はありません' />}
          onChange={changeArticle}
        />
      )}
    </>
  )
}
