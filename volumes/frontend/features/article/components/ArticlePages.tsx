'use client'

import { useCallback } from 'react'
import type { ReactNode } from 'react'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { LoadMore } from '@/components/ui/LoadMore'
import { useCursorPages } from '@/lib/useCursorPages'

import { withChange, withLatestChange } from '../lib/change'
import { articleElementId } from '../lib/elementId'

import { ArticleItem } from './ArticleItem'
import { ArticleListSkeleton } from './ArticleListSkeleton'
import classes from './ArticlePages.module.css'

import type { Article, ArticleList } from '../api/types'
import type { ArticleLayout } from '../hooks/useArticleLayout'

interface Props {
  name: string
  label: string
  layout: ArticleLayout
  fetchPage: (cursor: string | undefined, signal: AbortSignal) => Promise<ArticleList>
  empty: ReactNode
}

export function ArticlePages({ name, label, layout, fetchPage, empty }: Props) {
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
  } = useCursorPages<Article>(name, fetchItems, articleElementId, withLatestChange)

  if (articles === null) {
    if (error === null) return <ArticleListSkeleton />
    return <ErrorAlert message={`記事を読み込めません: ${error}`} onRetry={reload} />
  }
  if (articles.length === 0) return empty

  return (
    <>
      <ul aria-label={label} className={classes.list}>
        {articles.map((article) => (
          <ArticleItem
            key={article.id}
            article={article}
            layout={layout}
            onChange={(id, change) => update((current) => withChange(current, id, change))}
          />
        ))}
      </ul>
      <LoadMore hasMore={hasMore} loading={loading} error={error} onLoad={loadMore} />
    </>
  )
}
