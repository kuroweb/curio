'use client'

import { useCallback } from 'react'

import { Button } from '@mantine/core'

import { Notice } from '@/components/ui/Notice'

import { fetchArticles } from '../api/articles'

import { ArticlePages } from './ArticlePages'
import { NoArticles } from './NoArticles'

import type { ArticleLayout } from '../hooks/useArticleLayout'

interface Props {
  query: string
  sourceId: number | null
  unread: boolean
  layout: ArticleLayout
  onClear: () => void
}

function emptyTitle({ query, unread }: Pick<Props, 'query' | 'unread'>): string {
  if (query !== '') return `「${query}」に合う記事は見つかりません`
  return unread ? '未読の記事はありません' : 'この情報源の記事はありません'
}

export function ArticleResults({ query, sourceId, unread, layout, onClear }: Props) {
  const fetchPage = useCallback(
    (cursor: string | undefined, signal: AbortSignal) =>
      fetchArticles(
        { query: query || undefined, sourceId: sourceId ?? undefined, unread, cursor },
        signal,
      ),
    [query, sourceId, unread],
  )
  const filtered = query !== '' || sourceId !== null || unread

  return (
    <ArticlePages
      label='記事'
      layout={layout}
      fetchPage={fetchPage}
      empty={
        filtered ? (
          <Notice title={emptyTitle({ query, unread })}>
            <Button variant='default' onClick={onClear}>
              絞り込みを外す
            </Button>
          </Notice>
        ) : (
          <NoArticles title='記事はまだありません' />
        )
      }
    />
  )
}
