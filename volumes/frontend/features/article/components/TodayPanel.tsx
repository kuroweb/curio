'use client'

import Link from 'next/link'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { PageHeader } from '@/components/ui/PageHeader'
import { formatDay } from '@/lib/format'
import { usePolledData } from '@/lib/usePolledData'

import { fetchLatestEdition } from '../api/edition'
import { withReadInEdition } from '../lib/read'

import { EditionView } from './EditionView'
import { NoArticles } from './NoArticles'
import { ReadingProgress } from './ReadingProgress'

const REFRESH_INTERVAL_MS = 60_000

function NoTopics({ title }: { title: string }) {
  return (
    <NoArticles title={title}>
      <Link href='/article' className='btn btn-primary'>
        すべての記事を見る
      </Link>
    </NoArticles>
  )
}

export function TodayPanel() {
  const { data, error, refresh, update } = usePolledData(fetchLatestEdition, REFRESH_INTERVAL_MS)
  const edition = data?.edition

  const changeRead = (id: number, read: boolean) =>
    update((current) => withReadInEdition(current, id, read))

  return (
    <>
      <PageHeader title='今日'>
        {edition && (
          <p className='text-sm text-base-content/75'>
            <time dateTime={edition.issuedOn}>{formatDay(edition.issuedOn)}</time>
          </p>
        )}
      </PageHeader>
      {error !== null && (
        <div className='mb-6'>
          <ErrorAlert message={`紙面を読み込めません: ${error}`} onRetry={() => void refresh()} />
        </div>
      )}
      {data === null && error === null && <ListSkeleton />}
      {data && !edition && <NoTopics title='紙面はまだありません' />}
      {edition?.topics.length === 0 && <NoTopics title='この日の話題はありません' />}
      {edition && edition.topics.length > 0 && (
        <>
          <ReadingProgress articles={edition.topics.map((topic) => topic.articles[0])} />
          <EditionView topics={edition.topics} onReadChange={changeRead} />
        </>
      )}
    </>
  )
}
