'use client'

import { Badge, Box, Group, Paper, Text } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { formatDateTime, formatDay } from '@/lib/format'
import { usePolledData } from '@/lib/usePolledData'

import { fetchStatus } from '../api/status'

import classes from './StatusPanel.module.css'

import type { EditionStatus, Status } from '../api/types'

const REFRESH_INTERVAL_MS = 10_000
// worker は1分ごとに記録するので、2回続けて遅れたら止まっているとみなす。
const WORKER_TIMEOUT_MS = 180_000

const EDITION_STATES: Record<EditionStatus, { state: string; healthy: boolean }> = {
  composing: { state: '組んでいます', healthy: true },
  published: { state: '組み終えました', healthy: true },
  not_configured: { state: 'Claude のトークンが設定されていません', healthy: false },
  failed: { state: '組めませんでした', healthy: false },
}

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
  const name = '取得の処理（worker）'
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

function editionItem({ database, latestEdition }: Status): Item {
  const name = '紙面'
  if (database === 'unavailable') return { name, state: '確認できません', healthy: false }
  if (!latestEdition) return { name, state: 'まだ組んでいません', healthy: true }

  return {
    name,
    ...EDITION_STATES[latestEdition.status],
    detail: `${formatDay(latestEdition.issuedOn)}の紙面`,
  }
}

export function StatusPanel() {
  const { data, error, refresh } = usePolledData(loadStatus, REFRESH_INTERVAL_MS)

  if (error !== null) {
    return <ErrorAlert message='API に接続できません' onRetry={() => void refresh()} />
  }
  if (data === null) return <ListSkeleton />

  return (
    <Paper component='dl' withBorder maw={720} m={0} className={classes.list}>
      {[
        databaseItem(data.status),
        workerItem(data.status, data.checkedAt),
        editionItem(data.status),
      ].map((item) => (
        <Group key={item.name} justify='space-between' gap='xs' p='md'>
          <Text component='dt' fw={600}>
            {item.name}
          </Text>
          <Box component='dd' m={0}>
            <Badge size='lg' variant='light' color={item.healthy ? 'green' : 'red'}>
              {item.state}
            </Badge>
            {item.detail && (
              <Text size='sm' c='dimmed' mt={4}>
                {item.detail}
              </Text>
            )}
          </Box>
        </Group>
      ))}
    </Paper>
  )
}
