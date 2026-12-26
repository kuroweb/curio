'use client'

import { useState } from 'react'
import type { SubmitEvent } from 'react'

import { useRouter } from 'next/navigation'

import { createSource, updateSource } from '../api/sources'
import { errorMessage, formatInterval } from '../lib/format'

import { TrialFetchPanel } from './TrialFetchPanel'

import type { Source } from '../api/types'

const INTERVAL_OPTIONS = [30, 60, 120, 180, 360, 720, 1440]

export function SourceForm({ source }: { source?: Source }) {
  const router = useRouter()
  const [name, setName] = useState(source?.name ?? '')
  const [url, setUrl] = useState(source?.url ?? '')
  const [interval, setInterval] = useState(source?.fetchIntervalMinutes ?? null)
  const [enabled, setEnabled] = useState(source?.enabled ?? true)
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
      const body = { name, url, fetchIntervalMinutes: interval, enabled }
      await (source ? updateSource(source.id, body) : createSource(body))
      router.push('/source')
    } catch (error) {
      setError(errorMessage(error))
      setSaving(false)
    }
  }

  return (
    <form onSubmit={(event) => void submit(event)}>
      <label>
        名前
        <input
          required
          maxLength={100}
          value={name}
          onChange={(event) => setName(event.target.value)}
        />
      </label>
      <label>
        URL（RSS か Atom）
        <input
          type='url'
          required
          maxLength={2000}
          value={url}
          onChange={(event) => setUrl(event.target.value)}
        />
      </label>
      <TrialFetchPanel key={url} url={url} />
      <label>
        取得間隔
        <select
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
      </label>
      <label className='inline'>
        <input
          type='checkbox'
          checked={enabled}
          onChange={(event) => setEnabled(event.target.checked)}
        />
        有効にする（外すと休止し、集めた記事は残す）
      </label>
      {error !== null && <p role='alert'>{error}</p>}
      <button type='submit' disabled={saving}>
        {source ? '変更する' : '登録する'}
      </button>
    </form>
  )
}
