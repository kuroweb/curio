'use client'

import { useCallback } from 'react'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { LoadMore } from '@/components/ui/LoadMore'
import { Notice } from '@/components/ui/Notice'
import { useCursorPages } from '@/lib/useCursorPages'

import { fetchArticles } from '../api/articles'
import { articleElementId } from '../lib/elementId'
import { withRead } from '../lib/read'

import { ArticleList } from './ArticleList'
import { NoArticles } from './NoArticles'

interface Props {
  sourceId: number | null
  unread: boolean
  onClear: () => void
}

export function ArticleResults({ sourceId, unread, onClear }: Props) {
  const fetchPage = useCallback(
    async (cursor: string | undefined, signal: AbortSignal) => {
      const query = { sourceId: sourceId ?? undefined, unread, cursor }
      const { articles, nextCursor } = await fetchArticles(query, signal)
      return { items: articles, nextCursor }
    },
    [sourceId, unread],
  )
  const {
    items: articles,
    hasMore,
    loading,
    error,
    reload,
    loadMore,
    update,
  } = useCursorPages(fetchPage, articleElementId)

  if (articles === null) {
    if (error === null) return <ListSkeleton />
    return <ErrorAlert message={`記事を読み込めません: ${error}`} onRetry={reload} />
  }

  if (articles.length === 0) {
    if (sourceId === null && !unread) return <NoArticles title='記事はまだありません' />
    return (
      <Notice title={unread ? '未読の記事はありません' : 'この情報源の記事はありません'}>
        <button type='button' className='btn' onClick={onClear}>
          絞り込みを外す
        </button>
      </Notice>
    )
  }

  return (
    <>
      <ArticleList
        label='記事'
        articles={articles}
        onReadChange={(id, read) => update((current) => withRead(current, id, read))}
      />
      <LoadMore hasMore={hasMore} loading={loading} error={error} onLoad={loadMore} />
    </>
  )
}
