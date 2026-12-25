'use client'

import { useEffect, useState } from 'react'

import { fetchStatus } from '../api/status'

import type { Status } from '../api/types'

const REFRESH_INTERVAL_MS = 10_000

const DATABASE_LABELS: Record<Status['database'], string> = {
  ok: '接続できています',
  unavailable: '接続できません',
}

function workerLabel(status: Status): string {
  if (status.database === 'unavailable') return '確認できません'
  if (status.worker_last_processed_at === null) return 'まだ処理していません'
  return new Date(status.worker_last_processed_at).toLocaleString('ja-JP')
}

export function StatusPanel() {
  const [status, setStatus] = useState<Status | 'loading' | 'failed'>('loading')

  useEffect(() => {
    const controller = new AbortController()
    const refresh = async () => {
      try {
        const next = await fetchStatus(controller.signal)
        if (!controller.signal.aborted) setStatus(next)
      } catch {
        if (!controller.signal.aborted) setStatus('failed')
      }
    }

    void refresh()
    const timer = setInterval(() => void refresh(), REFRESH_INTERVAL_MS)
    return () => {
      clearInterval(timer)
      controller.abort()
    }
  }, [])

  return (
    <section aria-labelledby='status-heading'>
      <h2 id='status-heading'>稼働状況</h2>
      {status === 'loading' && <p>読み込み中</p>}
      {status === 'failed' && <p role='alert'>API に接続できません</p>}
      {typeof status === 'object' && (
        <dl>
          <dt>データベース</dt>
          <dd>{DATABASE_LABELS[status.database]}</dd>
          <dt>worker の最終処理</dt>
          <dd>{workerLabel(status)}</dd>
        </dl>
      )}
    </section>
  )
}
