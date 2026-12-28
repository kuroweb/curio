'use client'

import { useCallback } from 'react'
import type { ReactNode } from 'react'

import { Skeleton, Title } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { LoadMore } from '@/components/ui/LoadMore'
import { useCursorPages } from '@/lib/useCursorPages'

import { useToday } from '../hooks/useToday'
import { withChange, withLatestChange } from '../lib/change'
import { dayLabel, groupByDay } from '../lib/day'
import { articleElementId } from '../lib/elementId'

import { ArticleItem } from './ArticleItem'
import { ArticleListSkeleton } from './ArticleListSkeleton'
import classes from './ArticlePages.module.css'

import type { ListedArticle } from '../api/types'
import type { ArticleLayout } from '../hooks/useArticleLayout'

interface Props {
  name: string
  label: string
  query?: string
  layout: ArticleLayout
  byDay?: boolean
  toolbar?: ReactNode
  fetchPage: (
    cursor: string | undefined,
    signal: AbortSignal,
  ) => Promise<{ articles: ListedArticle[]; nextCursor: string | null }>
  empty: ReactNode
}

export function ArticlePages({
  name,
  label,
  query,
  layout,
  byDay = false,
  toolbar,
  fetchPage,
  empty,
}: Props) {
  const today = useToday()
  const fetchItems = useCallback(
    async (cursor: string | undefined, signal: AbortSignal) => {
      const { articles, nextCursor } = await fetchPage(cursor, signal)
      return { items: articles, nextCursor }
    },
    [fetchPage],
  )
  const {
    items: articles,
    hasMore,
    loading,
    error,
    reload,
    loadMore,
    update,
  } = useCursorPages<ListedArticle>(name, fetchItems, articleElementId, withLatestChange)

  if (articles === null) {
    if (error === null) {
      return (
        <>
          {toolbar && <Skeleton height={36} width={160} ml='auto' mb='md' aria-hidden='true' />}
          <ArticleListSkeleton layout={layout} byDay={byDay} />
        </>
      )
    }
    return <ErrorAlert message={`記事を読み込めません: ${error}`} onRetry={reload} />
  }
  if (articles.length === 0) return empty

  const list = (listLabel: string, shown: ListedArticle[]) => (
    <ul aria-label={listLabel} className={classes.list}>
      {shown.map((article) => (
        <ArticleItem
          key={article.id}
          article={article}
          query={query}
          layout={layout}
          dateFormat={byDay ? 'time' : 'date'}
          onChange={(id, change) => update((current) => withChange(current, id, change))}
        />
      ))}
    </ul>
  )

  return (
    <>
      {toolbar}
      {byDay
        ? groupByDay(articles).map(({ day, articles }) => {
            const title = dayLabel(day, today)
            return (
              <section key={day} aria-label={title} className={classes.day}>
                <Title order={2} className={classes.dayTitle}>
                  {title}
                </Title>
                {list(`${title}の${label}`, articles)}
              </section>
            )
          })
        : list(label, articles)}
      <LoadMore hasMore={hasMore} loading={loading} error={error} onLoad={loadMore} />
    </>
  )
}
