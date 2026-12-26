'use client'

import type { ReactNode } from 'react'

import Link from 'next/link'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { Notice } from '@/components/ui/Notice'
import { fetchSources } from '@/features/source/api/sources'
import { usePolledData } from '@/lib/usePolledData'

const REFRESH_INTERVAL_MS = 60_000

interface Props {
  title: string
  description: string
  children?: ReactNode
}

export function NoArticles({ title, description, children }: Props) {
  const { data: sources, error, refresh } = usePolledData(fetchSources, REFRESH_INTERVAL_MS)

  if (sources === null) {
    if (error === null) return <ListSkeleton />
    return (
      <ErrorAlert message={`情報源を読み込めません: ${error}`} onRetry={() => void refresh()} />
    )
  }
  if (sources.length === 0) {
    return (
      <Notice
        title='まず情報源を登録してください'
        description='RSS か Atom の URL を登録すると、記事を定期的に集めて、毎日読む分をここに出します。'
      >
        <Link href='/source/new' className='btn btn-primary'>
          情報源を登録する
        </Link>
      </Notice>
    )
  }
  return (
    <Notice title={title} description={description}>
      {children}
      <Link href='/source' className='btn'>
        情報源の取得の状況を見る
      </Link>
    </Notice>
  )
}
