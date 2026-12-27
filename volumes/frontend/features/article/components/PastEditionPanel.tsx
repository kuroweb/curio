'use client'

import { useCallback } from 'react'

import Link from 'next/link'
import { notFound } from 'next/navigation'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { Notice } from '@/components/ui/Notice'
import { PageHeader } from '@/components/ui/PageHeader'
import { formatDay } from '@/lib/format'

import { fetchEdition } from '../api/editions'
import { useEdition } from '../hooks/useEdition'
import { EDITION_PATH } from '../lib/path'

import { EditionContent } from './EditionContent'

export function PastEditionPanel({ date }: { date: string }) {
  const load = useCallback((signal: AbortSignal) => fetchEdition(date, signal), [date])
  const { data, error, refresh, changeRead } = useEdition(load)
  if (data?.edition === null) notFound()

  return (
    <>
      <PageHeader title={`${formatDay(date)}の紙面`}>
        <Link href={EDITION_PATH} className='link text-sm text-base-content/75'>
          過去の紙面
        </Link>
      </PageHeader>
      {error !== null && (
        <div className='mb-6'>
          <ErrorAlert message={`紙面を読み込めません: ${error}`} onRetry={() => void refresh()} />
        </div>
      )}
      {data === null && error === null && <ListSkeleton />}
      {data?.edition && (
        <EditionContent
          edition={data.edition}
          noTopics={<Notice title='この日の話題はありません' />}
          onReadChange={changeRead}
        />
      )}
    </>
  )
}
