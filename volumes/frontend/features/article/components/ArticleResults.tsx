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
  tabId: number | null
  unread: boolean
  layout: ArticleLayout
  onClear: () => void
}

type Filter = Pick<Props, 'query' | 'tabId' | 'unread'>

function emptyTitle({ query, tabId, unread }: Filter): string {
  if (query !== '') return `「${query}」に合う記事は見つかりません`
  if (tabId !== null) return '条件に合う記事はありません'
  return unread ? '未読の記事はありません' : 'この情報源の記事はありません'
}

export function ArticleResults({ query, sourceId, tabId, unread, layout, onClear }: Props) {
  const fetchPage = useCallback(
    (cursor: string | undefined, signal: AbortSignal) =>
      fetchArticles(
        {
          query: query || undefined,
          sourceId: sourceId ?? undefined,
          tabId: tabId ?? undefined,
          unread,
          cursor,
        },
        signal,
      ),
    [query, sourceId, tabId, unread],
  )
  const narrowed = query !== '' || sourceId !== null || tabId !== null

  return (
    <ArticlePages
      name={`articles-${sourceId}-${tabId}-${unread}-${query}`}
      label='記事'
      query={query}
      layout={layout}
      byDay={!narrowed}
      fetchPage={fetchPage}
      empty={
        narrowed || unread ? (
          <Notice title={emptyTitle({ query, tabId, unread })}>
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
