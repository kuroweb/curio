'use client'

import Link from 'next/link'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { PageHeader } from '@/components/ui/PageHeader'
import { usePolledData } from '@/lib/usePolledData'

import { fetchDailyPick } from '../api/dailyPick'
import { withReadInDailyPick } from '../lib/read'

import { ArticleList } from './ArticleList'
import { EditionNotice } from './EditionNotice'
import { EditionView } from './EditionView'
import { NoArticles } from './NoArticles'
import { ReadingProgress } from './ReadingProgress'

import type { DailyPick, Edition } from '../api/types'

const REFRESH_INTERVAL_MS = 60_000

interface ContentProps<T> {
  data: T
  onReadChange: (id: number, read: boolean) => void
}

function dateLabel(date: string): string {
  return new Date(date).toLocaleDateString('ja-JP', {
    timeZone: 'UTC',
    month: 'long',
    day: 'numeric',
    weekday: 'short',
  })
}

function AllArticlesLink() {
  return (
    <Link href='/article' className='btn btn-primary'>
      すべての記事を見る
    </Link>
  )
}

function EditionContent({ data: edition, onReadChange }: ContentProps<Edition>) {
  const { candidateCount, omittedCount, topics } = edition

  if (candidateCount + omittedCount === 0) {
    return (
      <NoArticles
        title='今日の紙面に載せる新しい記事はありません'
        description='前の紙面のあとに届いた記事がありませんでした。これから届く記事は、次の紙面の候補になります。'
      >
        <AllArticlesLink />
      </NoArticles>
    )
  }
  return (
    <>
      <p className='mb-4 text-sm text-base-content/75'>
        LLM が、{candidateCount}件の記事から重要度を判断して組んだ紙面です。
      </p>
      {topics.length > 0 && <ReadingProgress articles={topics.map((topic) => topic.articles[0])} />}
      <EditionView edition={edition} onReadChange={onReadChange} />
    </>
  )
}

function NewestContent({ data, onReadChange }: ContentProps<DailyPick>) {
  const { articles, editionStatus } = data

  return (
    <>
      {editionStatus !== 'published' && <EditionNotice status={editionStatus} />}
      {articles.length === 0 ? (
        <NoArticles
          title='今日読む記事はまだありません'
          description='この7日以内に公開された未読の記事が見つかると、ここに出ます。'
        >
          <AllArticlesLink />
        </NoArticles>
      ) : (
        <>
          <ReadingProgress articles={articles} />
          <ArticleList label='今日の記事' articles={articles} onReadChange={onReadChange} />
        </>
      )}
    </>
  )
}

export function TodayPanel() {
  const { data, error, refresh, update } = usePolledData(fetchDailyPick, REFRESH_INTERVAL_MS)

  const changeRead = (id: number, read: boolean) =>
    update((current) => withReadInDailyPick(current, id, read))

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
      {data &&
        (data.edition ? (
          <EditionContent data={data.edition} onReadChange={changeRead} />
        ) : (
          <NewestContent data={data} onReadChange={changeRead} />
        ))}
    </>
  )
}
