'use client'

import Link from 'next/link'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { PageHeader } from '@/components/ui/PageHeader'
import { usePolledData } from '@/lib/usePolledData'

import { fetchDailyPick } from '../api/dailyPick'
import { withRead } from '../lib/read'

import { ArticleList } from './ArticleList'
import { NoArticles } from './NoArticles'

import type { DailyPick } from '../api/types'

const REFRESH_INTERVAL_MS = 60_000

function dateLabel(date: string): string {
  return new Date(date).toLocaleDateString('ja-JP', {
    timeZone: 'UTC',
    month: 'long',
    day: 'numeric',
    weekday: 'short',
  })
}

function Progress({ articles }: { articles: DailyPick['articles'] }) {
  const total = articles.length
  const readCount = articles.filter((article) => article.read).length
  const remaining = total - readCount

  return (
    <div className='mb-6'>
      <div className='mb-2 flex items-baseline justify-between gap-4'>
        <p role='status' className='font-semibold'>
          {remaining === 0 ? '今日の分を読み終わりました' : `残り ${remaining}件`}
        </p>
        <p className='text-sm text-base-content/75 tabular-nums'>
          {total}件中 {readCount}件が既読
        </p>
      </div>
      <progress
        className='progress block h-1.5 progress-primary'
        value={readCount}
        max={total}
        aria-label='今日の分の進み具合'
      />
      {remaining === 0 && (
        <p className='mt-3 text-sm text-base-content/75'>
          続けて読むなら、
          <Link href='/article?unread=true' className='link'>
            ほかの未読の記事
          </Link>
          へ。
        </p>
      )}
    </div>
  )
}

export function TodayPanel() {
  const { data, error, refresh, update } = usePolledData(fetchDailyPick, REFRESH_INTERVAL_MS)

  const changeRead = (id: number, read: boolean) =>
    update((current) => ({ ...current, articles: withRead(current.articles, id, read) }))

  return (
    <>
      <PageHeader title='今日'>
        {data && (
          <p className='text-sm text-base-content/75'>
            <time dateTime={data.date}>{dateLabel(data.date)}</time>
          </p>
        )}
      </PageHeader>
      {error !== null && (
        <div className='mb-6'>
          <ErrorAlert
            message={`今日の記事を読み込めません: ${error}`}
            onRetry={() => void refresh()}
          />
        </div>
      )}
      {data === null && error === null && <ListSkeleton />}
      {data?.articles.length === 0 && (
        <NoArticles
          title='今日読む記事はまだありません'
          description='この7日以内に公開された未読の記事が見つかると、ここに出ます。'
        >
          <Link href='/article' className='btn btn-primary'>
            すべての記事を見る
          </Link>
        </NoArticles>
      )}
      {data && data.articles.length > 0 && (
        <>
          <Progress articles={data.articles} />
          <ArticleList label='今日の記事' articles={data.articles} onReadChange={changeRead} />
        </>
      )}
    </>
  )
}
