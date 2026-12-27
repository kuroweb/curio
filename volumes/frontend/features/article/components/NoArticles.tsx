'use client'

import type { ReactNode } from 'react'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { LinkButton } from '@/components/ui/LinkButton'
import { Notice } from '@/components/ui/Notice'
import { fetchSources } from '@/features/source/api/sources'
import { usePolledData } from '@/lib/usePolledData'

import { ArticleListSkeleton } from './ArticleListSkeleton'

const REFRESH_INTERVAL_MS = 60_000

interface Props {
  title: string
  children?: ReactNode
}

export function NoArticles({ title, children }: Props) {
  const { data: sources, error, refresh } = usePolledData(fetchSources, REFRESH_INTERVAL_MS)

  if (sources === null) {
    if (error === null) return <ArticleListSkeleton />
    return (
      <ErrorAlert message={`情報源を読み込めません: ${error}`} onRetry={() => void refresh()} />
    )
  }
  if (sources.length === 0) {
    return (
      <Notice title='まず情報源を登録してください'>
        <LinkButton href='/source/new'>情報源を登録する</LinkButton>
      </Notice>
    )
  }
  return (
    <Notice title={title}>
      {children}
      <LinkButton href='/source' variant='default'>
        情報源の取得の状況を見る
      </LinkButton>
    </Notice>
  )
}
