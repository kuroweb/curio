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
  fieldId: number | null
  unread: boolean
  layout: ArticleLayout
  onClear: () => void
}

type Filter = Pick<Props, 'query' | 'fieldId' | 'unread'>

function emptyTitle({ query, fieldId, unread }: Filter): string {
  if (query !== '') return `「${query}」に合う記事は見つかりません`
  if (fieldId !== null) return '条件に合う記事はありません'
  return unread ? '未読の記事はありません' : 'この情報源の記事はありません'
}

export function ArticleResults({ query, sourceId, fieldId, unread, layout, onClear }: Props) {
  const fetchPage = useCallback(
    (cursor: string | undefined, signal: AbortSignal) =>
      fetchArticles(
        {
          query: query || undefined,
          sourceId: sourceId ?? undefined,
          fieldId: fieldId ?? undefined,
          unread,
          cursor,
        },
        signal,
      ),
    [query, sourceId, fieldId, unread],
  )
  const narrowed = query !== '' || sourceId !== null || fieldId !== null

  return (
    <ArticlePages
      name={`articles-${sourceId}-${fieldId}-${unread}-${query}`}
      label='記事'
      query={query}
      layout={layout}
      byDay={!narrowed}
      fetchPage={fetchPage}
      empty={
        narrowed || unread ? (
          <Notice title={emptyTitle({ query, fieldId, unread })}>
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
