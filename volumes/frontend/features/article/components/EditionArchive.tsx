'use client'

import Link from 'next/link'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { LoadMore } from '@/components/ui/LoadMore'
import { Notice } from '@/components/ui/Notice'
import { formatDay } from '@/lib/format'
import { useCursorPages } from '@/lib/useCursorPages'

import { fetchEditions } from '../api/editions'
import { editionElementId } from '../lib/elementId'
import { EDITION_PATH } from '../lib/path'

import type { EditionSummary } from '../api/types'

async function fetchPage(cursor: string | undefined, signal: AbortSignal) {
  const { editions, nextCursor } = await fetchEditions({ cursor }, signal)
  return { items: editions, nextCursor }
}

function EditionRow({ edition }: { edition: EditionSummary }) {
  const { issuedOn, headline } = edition

  return (
    <li id={editionElementId(edition)} tabIndex={-1}>
      <Link
        href={`${EDITION_PATH}/${issuedOn}`}
        className='flex flex-col gap-1 py-3 underline-offset-4 hover:underline sm:flex-row sm:gap-6'
      >
        <time
          dateTime={issuedOn}
          className='shrink-0 text-sm text-base-content/75 sm:w-40 sm:leading-6'
        >
          {formatDay(issuedOn)}
        </time>
        <span
          className={headline === null ? 'text-base-content/75' : 'font-semibold wrap-anywhere'}
        >
          {headline ?? '話題はありません'}
        </span>
      </Link>
    </li>
  )
}

export function EditionArchive() {
  const {
    items: editions,
    hasMore,
    loading,
    error,
    reload,
    loadMore,
  } = useCursorPages(fetchPage, editionElementId)

  if (editions === null) {
    if (error === null) return <ListSkeleton />
    return <ErrorAlert message={`過去の紙面を読み込めません: ${error}`} onRetry={reload} />
  }
  if (editions.length === 0) return <Notice title='紙面はまだありません' />

  return (
    <>
      <ul aria-label='過去の紙面' className='divide-y divide-base-300 border-y border-base-300'>
        {editions.map((edition) => (
          <EditionRow key={edition.issuedOn} edition={edition} />
        ))}
      </ul>
      <LoadMore hasMore={hasMore} loading={loading} error={error} onLoad={loadMore} />
    </>
  )
}
