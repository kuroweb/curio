'use client'

import { useCallback, useEffect, useRef, useState } from 'react'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { Notice } from '@/components/ui/Notice'
import { errorMessage } from '@/lib/format'

import { fetchArticles } from '../api/articles'
import { withRead } from '../lib/read'

import { ArticleList } from './ArticleList'
import { NoArticles } from './NoArticles'

import type { Article } from '../api/types'

interface Props {
  sourceId: number | null
  unread: boolean
  onClear: () => void
}

export function ArticleResults({ sourceId, unread, onClear }: Props) {
  const [articles, setArticles] = useState<Article[] | null>(null)
  const [nextCursor, setNextCursor] = useState<string | null>(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [firstAddedId, setFirstAddedId] = useState<number | null>(null)
  const controllerRef = useRef<AbortController | null>(null)

  const load = useCallback(
    async (cursor?: string, shown: Article[] = []) => {
      controllerRef.current?.abort()
      const controller = new AbortController()
      controllerRef.current = controller
      setLoading(true)
      setError(null)
      try {
        const query = { sourceId: sourceId ?? undefined, unread, cursor }
        const page = await fetchArticles(query, controller.signal)
        if (controller.signal.aborted) return
        const shownIds = new Set(shown.map((article) => article.id))
        const added = page.articles.filter((article) => !shownIds.has(article.id))
        setArticles((current) => [...(current ?? []), ...added])
        setNextCursor(page.nextCursor)
        if (cursor !== undefined) setFirstAddedId(added[0]?.id ?? null)
      } catch (error) {
        if (!controller.signal.aborted) setError(errorMessage(error))
      }
      if (!controller.signal.aborted) setLoading(false)
    },
    [sourceId, unread],
  )

  useEffect(() => {
    void load()
    return () => controllerRef.current?.abort()
  }, [load])

  // 続きを読み込むボタンは足した記事の下へ動くので、キーボードの位置を足した記事の先頭に合わせる。
  useEffect(() => {
    if (firstAddedId === null) return
    document.getElementById(`article-${firstAddedId}`)?.focus({ preventScroll: true })
  }, [firstAddedId])

  if (articles === null) {
    if (error === null) return <ListSkeleton />
    return <ErrorAlert message={`記事を読み込めません: ${error}`} onRetry={() => void load()} />
  }

  if (articles.length === 0) {
    if (sourceId === null && !unread) {
      return (
        <NoArticles
          title='記事はまだありません'
          description='登録した情報源から取得できると、ここに出ます。'
        />
      )
    }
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
        onReadChange={(id, read) =>
          setArticles((current) => current && withRead(current, id, read))
        }
      />
      <div className='mt-6 flex flex-col items-center gap-4'>
        {error !== null && <ErrorAlert message={`続きを読み込めません: ${error}`} />}
        {nextCursor === null ? (
          <p className='text-sm text-base-content/75'>すべて表示しました</p>
        ) : (
          <button
            type='button'
            className='btn'
            aria-disabled={loading}
            onClick={() => {
              if (!loading) void load(nextCursor, articles)
            }}
          >
            {loading ? '読み込み中' : '続きを読み込む'}
          </button>
        )}
      </div>
    </>
  )
}
