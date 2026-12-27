'use client'

import { useState } from 'react'

import { Badge, Box, Button, Group, Paper, SimpleGrid, Text, Title } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { LinkButton } from '@/components/ui/LinkButton'
import { PendingButton } from '@/components/ui/PendingButton'
import { errorMessage, formatDateTime } from '@/lib/format'

import { requestSourceFetch, updateSource } from '../api/sources'
import { FETCH_METHOD_LABELS, formatInterval, formatTarget } from '../lib/format'

import { DeleteSourceDialog } from './DeleteSourceDialog'

import type { Source } from '../api/types'

interface Props {
  source: Source
  onChange: (source: Source) => void
  onDelete: (source: Source) => void
}

function stateBadge(source: Source): { label: string; color: string } {
  if (!source.enabled) return { label: '休止中', color: 'gray' }
  if (source.fetching) return { label: '取得中', color: 'blue' }
  if (source.lastError !== null) return { label: '失敗', color: 'red' }
  if (source.lastSucceededAt === null) return { label: '未取得', color: 'gray' }
  return { label: '正常', color: 'green' }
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
  const [running, setRunning] = useState<'fetch' | 'toggle' | null>(null)
  const [deleting, setDeleting] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const headingId = `source-${source.id}`
  const badge = stateBadge(source)

  const run = async (name: 'fetch' | 'toggle', action: () => Promise<Source>) => {
    setRunning(name)
    setError(null)
    try {
      onChange(await action())
    } catch (error) {
      setError(errorMessage(error))
    } finally {
      setRunning(null)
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
    <Paper component='section' withBorder p={{ base: 'md', sm: 'lg' }} aria-labelledby={headingId}>
      <Group justify='space-between' align='flex-start' gap='sm' wrap='nowrap'>
        <Title order={2} id={headingId} style={{ overflowWrap: 'anywhere' }}>
          {source.name}
        </Title>
        <Badge size='lg' variant='light' color={badge.color} flex='none'>
          {badge.label}
        </Badge>
      </Group>
      <Text size='sm' c='dimmed' mt={4} style={{ overflowWrap: 'anywhere' }}>
        {FETCH_METHOD_LABELS[source.fetchMethod]}
        <br />
        {formatTarget(source)}
      </Text>
      <SimpleGrid
        component='dl'
        cols={{ base: 2, sm: 4 }}
        spacing='md'
        verticalSpacing='sm'
        my='md'
      >
        {details.map(([term, description]) => (
          <div key={term}>
            <Text component='dt' size='xs' c='dimmed'>
              {term}
            </Text>
            <Text component='dd' size='sm' m={0}>
              {description}
            </Text>
          </div>
        ))}
      </SimpleGrid>
      {source.lastError !== null && (
        <Text size='sm' c='red' mb='sm' style={{ overflowWrap: 'anywhere' }}>
          取得に失敗しています
          {source.failureCount > 0 && `（相手サイトの失敗が連続${source.failureCount}回）`}:{' '}
          {source.lastError}
        </Text>
      )}
      {source.allItemsNew && (
        <Text size='sm' c='yellow' mb='sm'>
          全件が新着でした。取りこぼした記事があるかもしれません
        </Text>
      )}
      <Group gap='xs'>
        <PendingButton
          variant='default'
          size='xs'
          pending={running === 'fetch'}
          disabled={running === 'toggle' || source.fetching || !source.enabled}
          onClick={() => void run('fetch', () => requestSourceFetch(source.id))}
        >
          今すぐ取得
        </PendingButton>
        <PendingButton
          variant='default'
          size='xs'
          pending={running === 'toggle'}
          disabled={running === 'fetch'}
          onClick={() =>
            void run('toggle', () => updateSource(source.id, { enabled: !source.enabled }))
          }
        >
          {source.enabled ? '休止する' : '再開する'}
        </PendingButton>
        <LinkButton href={`/source/${source.id}`} variant='default' size='xs'>
          変更
        </LinkButton>
        <Button variant='subtle' color='red' size='xs' onClick={() => setDeleting(true)}>
          削除
        </Button>
      </Group>
      {error !== null && (
        <Box mt='sm'>
          <ErrorAlert message={error} />
        </Box>
      )}
      <DeleteSourceDialog
        source={source}
        opened={deleting}
        onDelete={() => onDelete(source)}
        onClose={() => setDeleting(false)}
      />
    </Paper>
  )
}
