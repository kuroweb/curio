'use client'

import Link from 'next/link'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { PageHeader } from '@/components/ui/PageHeader'
import { formatDay } from '@/lib/format'

import { fetchLatestEdition } from '../api/editions'
import { useEdition } from '../hooks/useEdition'
import { EDITION_PATH } from '../lib/path'

import { EditionContent } from './EditionContent'
import { NoArticles } from './NoArticles'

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
  const { data, error, refresh, changeRead } = useEdition(fetchLatestEdition)
  const edition = data?.edition

  return (
    <>
      <PageHeader title='今日'>
        {edition && (
          <p className='flex items-baseline gap-4 text-sm text-base-content/75'>
            <time dateTime={edition.issuedOn}>{formatDay(edition.issuedOn)}</time>
            <Link href={EDITION_PATH} className='link'>
              過去の紙面
            </Link>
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
      {edition && (
        <EditionContent
          edition={edition}
          noTopics={<NoTopics title='この日の話題はありません' />}
          onReadChange={changeRead}
        />
      )}
    </>
  )
}
