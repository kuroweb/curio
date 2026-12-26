'use client'

import { useState } from 'react'

import Link from 'next/link'

import { errorMessage, formatDateTime } from '@/lib/format'

import { requestSourceFetch, updateSource } from '../api/sources'
import { formatInterval } from '../lib/format'

import { DeleteSourceDialog } from './DeleteSourceDialog'

import type { Source } from '../api/types'

interface Props {
  source: Source
  onChange: (source: Source) => void
  onDelete: (source: Source) => void
}

function stateBadge(source: Source): { label: string; className: string } {
  if (!source.enabled) return { label: '休止中', className: 'badge-outline' }
  if (source.fetching) return { label: '取得中', className: 'badge-info' }
  if (source.lastError !== null) return { label: '失敗', className: 'badge-error' }
  if (source.lastSucceededAt === null) return { label: '未取得', className: 'badge-outline' }
  return { label: '正常', className: 'badge-success badge-outline' }
}

function nextFetchLabel(source: Source): string {
  if (!source.enabled) return '再開するまで取得しません'
  if (source.fetching) return 'いま取得しています'
  return formatDateTime(source.nextFetchAt)
}

function countLabel(source: Source): string {
  if (source.itemCount === null) return 'まだありません'
  return `${source.itemCount}件（新着 ${source.newItemCount ?? 0}件）`
}

export function SourceItem({ source, onChange, onDelete }: Props) {
  const [busy, setBusy] = useState(false)
  const [deleting, setDeleting] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const headingId = `source-${source.id}`
  const badge = stateBadge(source)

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

  const details = [
    ['取得間隔', formatInterval(source.fetchIntervalMinutes)],
    ['直近の件数', countLabel(source)],
    [
      '最終成功',
      source.lastSucceededAt === null ? 'まだありません' : formatDateTime(source.lastSucceededAt),
    ],
    ['次回の予定', nextFetchLabel(source)],
  ]

  return (
    <section className='py-5' aria-labelledby={headingId}>
      <div className='flex items-start justify-between gap-3'>
        <h2 id={headingId} className='text-lg leading-snug font-semibold wrap-anywhere'>
          {source.name}
        </h2>
        <span className={`badge mt-0.5 shrink-0 badge-sm ${badge.className}`}>{badge.label}</span>
      </div>
      <p className='mt-0.5 text-sm wrap-anywhere text-base-content/75'>{source.url}</p>
      <dl className='mt-3 grid grid-cols-2 gap-x-4 gap-y-3 text-sm sm:grid-cols-4'>
        {details.map(([term, description]) => (
          <div key={term}>
            <dt className='text-base-content/75'>{term}</dt>
            <dd>{description}</dd>
          </div>
        ))}
      </dl>
      {source.lastError !== null && (
        <p className='mt-3 text-sm wrap-anywhere text-error'>
          取得に失敗しています
          {source.failureCount > 0 && `（相手サイトの失敗が連続${source.failureCount}回）`}:{' '}
          {source.lastError}
        </p>
      )}
      {source.allItemsNew && (
        <p className='mt-3 text-sm text-warning'>
          全件が新着でした。取りこぼした記事があるかもしれません
        </p>
      )}
      {error !== null && (
        <p role='alert' className='mt-3 text-sm wrap-anywhere text-error'>
          {error}
        </p>
      )}
      <div className='mt-4 flex flex-wrap gap-2'>
        <button
          type='button'
          className='btn btn-sm'
          disabled={busy || source.fetching || !source.enabled}
          onClick={() => void run(() => requestSourceFetch(source.id))}
        >
          今すぐ取得
        </button>
        <button
          type='button'
          className='btn btn-sm'
          disabled={busy}
          onClick={() => void run(() => updateSource(source.id, { enabled: !source.enabled }))}
        >
          {source.enabled ? '休止する' : '再開する'}
        </button>
        <Link href={`/source/${source.id}`} className='btn btn-sm'>
          変更
        </Link>
        <button
          type='button'
          className='btn text-error btn-ghost btn-sm'
          onClick={() => setDeleting(true)}
        >
          削除
        </button>
      </div>
      {deleting && (
        <DeleteSourceDialog
          source={source}
          onDelete={() => onDelete(source)}
          onClose={() => setDeleting(false)}
        />
      )}
    </section>
  )
}
