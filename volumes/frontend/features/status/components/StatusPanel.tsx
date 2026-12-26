'use client'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { formatDateTime } from '@/lib/format'
import { usePolledData } from '@/lib/usePolledData'

import { fetchStatus } from '../api/status'

import type { Status } from '../api/types'

const REFRESH_INTERVAL_MS = 10_000
// worker は1分ごとに記録するので、2回続けて遅れたら止まっているとみなす。
const WORKER_TIMEOUT_MS = 180_000

interface Item {
  name: string
  state: string
  healthy: boolean
  detail?: string
}

async function loadStatus(signal: AbortSignal) {
  return { status: await fetchStatus(signal), checkedAt: Date.now() }
}

function databaseItem({ database }: Status): Item {
  const healthy = database === 'ok'
  return { name: 'データベース', state: healthy ? '接続できています' : '接続できません', healthy }
}

function workerItem({ database, workerLastProcessedAt }: Status, checkedAt: number): Item {
  const name = '収集の処理（worker）'
  if (database === 'unavailable') return { name, state: '確認できません', healthy: false }
  if (workerLastProcessedAt === null) return { name, state: 'まだ処理していません', healthy: false }

  const healthy = checkedAt - Date.parse(workerLastProcessedAt) < WORKER_TIMEOUT_MS
  return {
    name,
    state: healthy ? '動いています' : '止まっている可能性があります',
    healthy,
    detail: `最後に処理した時刻: ${formatDateTime(workerLastProcessedAt)}`,
  }
}

export function StatusPanel() {
  const { data, error, refresh } = usePolledData(loadStatus, REFRESH_INTERVAL_MS)

  if (error !== null) {
    return <ErrorAlert message='API に接続できません' onRetry={() => void refresh()} />
  }
  if (data === null) return <ListSkeleton />

  return (
    <dl className='divide-y divide-base-300 border-y border-base-300'>
      {[databaseItem(data.status), workerItem(data.status, data.checkedAt)].map((item) => (
        <div
          key={item.name}
          className='flex flex-col gap-1 py-4 sm:flex-row sm:items-baseline sm:justify-between sm:gap-6'
        >
          <dt className='font-semibold'>{item.name}</dt>
          <dd className='sm:text-right'>
            <span className='inline-flex items-center gap-2'>
              <span
                className={`status ${item.healthy ? 'status-success' : 'status-error'}`}
                aria-hidden='true'
              />
              {item.state}
            </span>
            {item.detail && <p className='mt-1 text-sm text-base-content/75'>{item.detail}</p>}
          </dd>
        </div>
      ))}
    </dl>
  )
}
