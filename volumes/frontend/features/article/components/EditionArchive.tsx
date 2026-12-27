'use client'

import { useId } from 'react'

import { Title } from '@mantine/core'
import Link from 'next/link'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { LoadMore } from '@/components/ui/LoadMore'
import { Notice } from '@/components/ui/Notice'
import { useCursorPages } from '@/lib/useCursorPages'

import { fetchEditions } from '../api/editions'
import { editionElementId } from '../lib/elementId'
import { formatMonth, groupByMonth } from '../lib/month'
import { EDITION_PATH } from '../lib/path'

import { ArticleEyecatch } from './ArticleEyecatch'
import linkClasses from './ArticleLink.module.css'
import { ArticleListSkeleton } from './ArticleListSkeleton'
import classes from './EditionArchive.module.css'
import { EditionDate } from './EditionDate'
import { ReadingKeys } from './ReadingKeys'

import type { EditionSummary } from '../api/types'

async function fetchPage(cursor: string | undefined, signal: AbortSignal) {
  const { editions, nextCursor } = await fetchEditions({ cursor }, signal)
  return { items: editions, nextCursor }
}

function EditionRow({ edition }: { edition: EditionSummary }) {
  const id = useId()
  const { issuedOn, topics, leadArticle } = edition
  const [lead, ...others] = topics

  return (
    <li id={editionElementId(edition)} tabIndex={-1} data-reading-item className={classes.row}>
      <div className={classes.date}>
        <EditionDate id={`${id}-date`} issuedOn={issuedOn} />
      </div>
      <div className={classes.lead} data-empty={lead === undefined || undefined}>
        <Link
          id={`${id}-link`}
          href={`${EDITION_PATH}/${issuedOn}`}
          aria-labelledby={`${id}-date ${id}-link`}
          data-reading-link
          className={`${linkClasses.link} ${linkClasses.stretched}`}
        >
          {lead?.headline ?? '話題はありません'}
        </Link>
      </div>
      {others.length > 0 && (
        <ul className={classes.topics}>
          {others.map((topic) => (
            <li key={topic.id}>{topic.headline}</li>
          ))}
        </ul>
      )}
      {leadArticle && (
        <div className={classes.eyecatch}>
          <ArticleEyecatch article={leadArticle} />
        </div>
      )}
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
  } = useCursorPages('editions', fetchPage, editionElementId)

  if (editions === null) {
    if (error === null) return <ArticleListSkeleton />
    return <ErrorAlert message={`紙面一覧を読み込めません: ${error}`} onRetry={reload} />
  }
  if (editions.length === 0) return <Notice title='紙面はまだありません' />

  return (
    <>
      <ReadingKeys />
      {groupByMonth(editions).map(({ month, editions }) => (
        <section key={month} aria-label={formatMonth(month)} className={classes.month}>
          <Title order={2}>{formatMonth(month)}</Title>
          <ul aria-label={`${formatMonth(month)}の紙面`} className={classes.list}>
            {editions.map((edition) => (
              <EditionRow key={edition.issuedOn} edition={edition} />
            ))}
          </ul>
        </section>
      ))}
      <LoadMore hasMore={hasMore} loading={loading} error={error} onLoad={loadMore} />
    </>
  )
}
