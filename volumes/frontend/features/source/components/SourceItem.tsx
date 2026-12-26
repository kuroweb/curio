'use client'

import { useState } from 'react'

import Link from 'next/link'

import { requestSourceFetch, updateSource } from '../api/sources'
import { errorMessage, formatDateTime, formatInterval } from '../lib/format'

import type { Source } from '../api/types'

interface Props {
  source: Source
  onChange: (source: Source) => void
}

function nextFetchLabel(source: Source): string {
  if (!source.enabled) return '休止中'
  if (source.fetching) return '取得中'
  return formatDateTime(source.nextFetchAt)
}

function countLabel(source: Source): string {
  if (source.itemCount === null) return 'まだありません'
  return `${source.itemCount}件（新着 ${source.newItemCount ?? 0}件）`
}

export function SourceItem({ source, onChange }: Props) {
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const headingId = `source-${source.id}`

  const run = async (action: () => Promise<Source>) => {
    setBusy(true)
    setError(null)
    try {
      onChange(await action())
    } catch (error) {
      setError(errorMessage(error))
    } finally {
      setBusy(false)
    }
  }

  return (
    <section className='card' aria-labelledby={headingId}>
      <h2 id={headingId}>{source.name}</h2>
      <p className='url'>{source.url}</p>
      <dl>
        <dt>取得間隔</dt>
        <dd>{formatInterval(source.fetchIntervalMinutes)}</dd>
        <dt>最終成功</dt>
        <dd>
          {source.lastSucceededAt === null
            ? 'まだありません'
            : formatDateTime(source.lastSucceededAt)}
        </dd>
        <dt>次回の予定</dt>
        <dd>{nextFetchLabel(source)}</dd>
        <dt>直近の件数</dt>
        <dd>{countLabel(source)}</dd>
      </dl>
      {source.allItemsNew && (
        <p className='notice'>全件が新着でした。取りこぼした記事があるかもしれません</p>
      )}
      {source.lastError !== null && (
        <p className='failure'>
          取得に失敗しています（連続{source.failureCount}回）: {source.lastError}
        </p>
      )}
      {error !== null && <p role='alert'>{error}</p>}
      <div className='actions'>
        <button
          type='button'
          disabled={busy || source.fetching || !source.enabled}
          onClick={() => void run(() => requestSourceFetch(source.id))}
        >
          今すぐ取得
        </button>
        <button
          type='button'
          disabled={busy}
          onClick={() => void run(() => updateSource(source.id, { enabled: !source.enabled }))}
        >
          {source.enabled ? '休止する' : '再開する'}
        </button>
        <Link href={`/source/${source.id}`}>変更</Link>
      </div>
    </section>
  )
}
