'use client'

import { Badge, Group, Paper, Stack, Text } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { formatDateTime, formatDay } from '@/lib/format'
import { usePolledData } from '@/lib/usePolledData'

import { fetchStatus } from '../api/status'

import { LlmUsageSection } from './LlmUsageSection'
import classes from './StatusPanel.module.css'

import type { EditionStatus, Status } from '../api/types'

const REFRESH_INTERVAL_MS = 10_000
// worker は1分ごとに記録するので、2回続けて遅れたら止まっているとみなす。
const WORKER_TIMEOUT_MS = 180_000

// 成功は緑、失敗は赤、どちらでもない状態は無彩色にする。
type StateColor = 'green' | 'red' | 'gray'

const EDITION_STATES: Record<EditionStatus, { state: string; color: StateColor }> = {
  composing: { state: '組んでいます', color: 'gray' },
  published: { state: '組み終えました', color: 'green' },
  no_candidates: { state: '候補の記事がありません', color: 'gray' },
  not_configured: { state: 'Claude のトークンが設定されていません', color: 'red' },
  failed: { state: '組めませんでした', color: 'red' },
}

interface Item {
  name: string
  state: string
  color: StateColor
  detail?: string
}

async function loadStatus(signal: AbortSignal) {
  return { status: await fetchStatus(signal), checkedAt: Date.now() }
}

function databaseItem({ database }: Status): Item {
  const name = 'データベース'
  return database === 'ok'
    ? { name, state: '接続できています', color: 'green' }
    : { name, state: '接続できません', color: 'red' }
}

function workerItem({ database, workerLastProcessedAt }: Status, checkedAt: number): Item {
  const name = '取得の処理（worker）'
  if (database === 'unavailable') return { name, state: '確認できません', color: 'gray' }
  if (workerLastProcessedAt === null) return { name, state: 'まだ処理していません', color: 'gray' }

  const healthy = checkedAt - Date.parse(workerLastProcessedAt) < WORKER_TIMEOUT_MS
  return {
    name,
    state: healthy ? '動いています' : '止まっている可能性があります',
    color: healthy ? 'green' : 'red',
    detail: `最後に処理した時刻: ${formatDateTime(workerLastProcessedAt)}`,
  }
}

function editionItem({ database, latestEdition }: Status): Item {
  const name = '紙面'
  if (database === 'unavailable') return { name, state: '確認できません', color: 'gray' }
  if (!latestEdition) return { name, state: 'まだ組んでいません', color: 'gray' }

  return {
    name,
    ...EDITION_STATES[latestEdition.status],
    detail: `${formatDay(latestEdition.issuedOn)}の紙面`,
  }
}

export function StatusPanel() {
  const { data, error, refresh } = usePolledData(loadStatus, REFRESH_INTERVAL_MS)

  if (error !== null) {
    return <ErrorAlert message='API に接続できません' onRetry={refresh} />
  }
  if (data === null) return <ListSkeleton />

  return (
    <>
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
            <Stack component='dd' gap={4} align='flex-end' ta='right' m={0} ml='auto'>
              <Badge size='lg' variant='light' color={item.color}>
                {item.state}
              </Badge>
              {item.detail && (
                <Text size='sm' c='dimmed'>
                  {item.detail}
                </Text>
              )}
            </Stack>
          </Group>
        ))}
      </Paper>
      {data.status.llmUsage && <LlmUsageSection days={data.status.llmUsage} />}
    </>
  )
}
