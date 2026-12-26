'use client'

import { useEffect, useRef, useState } from 'react'

import Link from 'next/link'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { Notice } from '@/components/ui/Notice'
import { usePolledData } from '@/lib/usePolledData'

import { fetchSources } from '../api/sources'

import { SourceItem } from './SourceItem'

import type { Source } from '../api/types'

const REFRESH_INTERVAL_MS = 5_000

export function SourceList() {
  const { data: sources, error, refresh, update } = usePolledData(fetchSources, REFRESH_INTERVAL_MS)
  const [deletedName, setDeletedName] = useState<string | null>(null)
  const deletedRef = useRef<HTMLParagraphElement>(null)

  useEffect(() => {
    if (deletedName !== null) deletedRef.current?.focus()
  }, [deletedName])

  const replace = (updated: Source) =>
    update((current) => current.map((source) => (source.id === updated.id ? updated : source)))

  const remove = (deleted: Source) => {
    update((current) => current.filter((source) => source.id !== deleted.id))
    setDeletedName(deleted.name)
  }

  return (
    <>
      {error !== null && (
        <div className='mb-6'>
          <ErrorAlert message={`情報源を読み込めません: ${error}`} onRetry={() => void refresh()} />
        </div>
      )}
      {deletedName !== null && (
        <p ref={deletedRef} tabIndex={-1} className='mb-6 text-sm wrap-anywhere'>
          「{deletedName}」を削除しました
        </p>
      )}
      {sources === null && error === null && <ListSkeleton />}
      {sources?.length === 0 && (
        <Notice
          title='情報源はまだ登録されていません'
          description='RSS か Atom の URL を登録すると、記事を定期的に集めます。'
        >
          <Link href='/source/new' className='btn btn-primary'>
            最初の情報源を登録する
          </Link>
        </Notice>
      )}
      {sources && sources.length > 0 && (
        <div className='divide-y divide-base-300 border-y border-base-300'>
          {sources.map((source) => (
            <SourceItem key={source.id} source={source} onChange={replace} onDelete={remove} />
          ))}
        </div>
      )}
    </>
  )
}
