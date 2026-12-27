'use client'

import { useState } from 'react'
import type { SubmitEvent } from 'react'

import Link from 'next/link'
import { useRouter } from 'next/navigation'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { errorMessage } from '@/lib/format'

import { createSource, updateSource } from '../api/sources'
import { formatInterval } from '../lib/format'

import { TrialFetchPanel } from './TrialFetchPanel'

import type { CreateSourceRequest, Source } from '../api/types'

const INTERVAL_OPTIONS = [30, 60, 120, 180, 360, 720, 1440]

export function SourceForm({ source }: { source?: Source }) {
  const router = useRouter()
  const [name, setName] = useState(source?.name ?? '')
  const [url, setUrl] = useState(source?.url ?? '')
  const [interval, setInterval] = useState(source?.fetchIntervalMinutes ?? null)
  const [enabled, setEnabled] = useState(source?.enabled ?? true)
  const [readArticlePages, setReadArticlePages] = useState(source?.readArticlePages ?? true)
  const hasUrl = source?.fetchMethod !== 'hacker_news'
  const [saving, setSaving] = useState(false)
  const [error, setError] = useState<string | null>(null)

  const savedInterval = source?.fetchIntervalMinutes ?? null
  const intervalOptions =
    savedInterval === null || INTERVAL_OPTIONS.includes(savedInterval)
      ? INTERVAL_OPTIONS
      : [...INTERVAL_OPTIONS, savedInterval].sort((a, b) => a - b)

  const submit = async (event: SubmitEvent) => {
    event.preventDefault()
    setSaving(true)
    setError(null)
    try {
      const body = {
        name,
        ...(hasUrl && { url }),
        fetchIntervalMinutes: interval,
        enabled,
        readArticlePages,
      }
      await (source ? updateSource(source.id, body) : createSource(body as CreateSourceRequest))
      router.push('/source')
    } catch (error) {
      setError(errorMessage(error))
      setSaving(false)
    }
  }

  return (
    <form className='max-w-xl space-y-6' onSubmit={(event) => void submit(event)}>
      <div>
        <label htmlFor='source-name' className='mb-1.5 block font-semibold'>
          名前
        </label>
        <input
          id='source-name'
          className='input w-full'
          required
          maxLength={100}
          value={name}
          onChange={(event) => setName(event.target.value)}
        />
      </div>
      {hasUrl && (
        <div>
          <label htmlFor='source-url' className='mb-1.5 block font-semibold'>
            URL（RSS か Atom）
          </label>
          <input
            id='source-url'
            type='url'
            inputMode='url'
            className='input w-full'
            placeholder='https://example.com/feed.xml'
            required
            maxLength={2000}
            value={url}
            onChange={(event) => setUrl(event.target.value)}
          />
          <TrialFetchPanel key={url} url={url} />
        </div>
      )}
      <div>
        <label htmlFor='source-interval' className='mb-1.5 block font-semibold'>
          取得間隔
        </label>
        <select
          id='source-interval'
          className='select w-full'
          value={interval ?? ''}
          onChange={(event) =>
            setInterval(event.target.value === '' ? null : Number(event.target.value))
          }
        >
          <option value=''>自動（投稿の頻度から決める）</option>
          {intervalOptions.map((minutes) => (
            <option key={minutes} value={minutes}>
              {formatInterval(minutes)}
            </option>
          ))}
        </select>
      </div>
      <div className='flex items-start gap-3'>
        <input
          id='source-read-article-pages'
          type='checkbox'
          className='checkbox mt-0.5 checkbox-primary checkbox-sm'
          aria-describedby='source-read-article-pages-hint'
          checked={readArticlePages}
          onChange={(event) => setReadArticlePages(event.target.checked)}
        />
        <div>
          <label htmlFor='source-read-article-pages' className='font-semibold'>
            記事のページも読む
          </label>
          <p id='source-read-article-pages-hint' className='text-sm text-base-content/75'>
            冒頭の文章か画像が RSS にない新しい記事だけ、ページを1回読んで補います。
          </p>
        </div>
      </div>
      <div className='flex items-start gap-3'>
        <input
          id='source-enabled'
          type='checkbox'
          className='checkbox mt-0.5 checkbox-primary checkbox-sm'
          aria-describedby='source-enabled-hint'
          checked={enabled}
          onChange={(event) => setEnabled(event.target.checked)}
        />
        <div>
          <label htmlFor='source-enabled' className='font-semibold'>
            有効にする
          </label>
          <p id='source-enabled-hint' className='text-sm text-base-content/75'>
            外すと休止し、集めた記事は残します。
          </p>
        </div>
      </div>
      {error !== null && <ErrorAlert message={error} />}
      <div className='flex gap-2 border-t border-base-300 pt-6'>
        <button type='submit' className='btn btn-primary' disabled={saving}>
          {source ? '変更する' : '登録する'}
        </button>
        <Link href='/source' className='btn btn-ghost'>
          キャンセル
        </Link>
      </div>
    </form>
  )
}
