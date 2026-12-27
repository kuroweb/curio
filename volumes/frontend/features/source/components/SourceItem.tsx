'use client'

import type { ReactNode } from 'react'
import { useState } from 'react'

import { Alert, Box, Button, Group, Paper, Text, Title } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { LinkButton } from '@/components/ui/LinkButton'
import { PendingButton } from '@/components/ui/PendingButton'
import { errorMessage, formatDateTime } from '@/lib/format'

import { requestSourceFetch, updateSource } from '../api/sources'
import { FETCH_METHOD_LABELS, formatInterval, formatSearch } from '../lib/format'

import { DeleteSourceDialog } from './DeleteSourceDialog'
import { AlertIcon } from './SourceIcons'
import classes from './SourceItem.module.css'
import { SourceStateBadge } from './SourceStateBadge'

import type { Source } from '../api/types'

interface Props {
  source: Source
  onChange: (source: Source) => void
  onDelete: (source: Source) => void
}

function DateTime({ value }: { value: string }) {
  return <time dateTime={value}>{formatDateTime(value)}</time>
}

function resultItems(source: Source): { term: string; value: ReactNode; empty: boolean }[] {
  const { enabled, fetching, lastSucceededAt, itemCount, newItemCount, nextFetchAt } = source
  const waiting = !enabled ? '再開するまで取得しません' : fetching ? 'いま取得しています' : null

  return [
    {
      term: '最終成功',
      value: lastSucceededAt === null ? 'まだありません' : <DateTime value={lastSucceededAt} />,
      empty: lastSucceededAt === null,
    },
    {
      term: '直近の件数',
      value:
        itemCount === null ? 'まだありません' : `${itemCount}件（新着 ${newItemCount ?? 0}件）`,
      empty: itemCount === null,
    },
    {
      term: '次回の予定',
      value: waiting ?? <DateTime value={nextFetchAt} />,
      empty: waiting !== null,
    },
  ]
}

export function SourceItem({ source, onChange, onDelete }: Props) {
  const [running, setRunning] = useState<'fetch' | 'toggle' | null>(null)
  const [deleting, setDeleting] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const headingId = `source-${source.id}`

  const run = async (name: 'fetch' | 'toggle', failure: string, action: () => Promise<Source>) => {
    setRunning(name)
    setError(null)
    try {
      onChange(await action())
    } catch (error) {
      setError(`${failure}: ${errorMessage(error)}`)
    } finally {
      setRunning(null)
    }
  }

  return (
    <Paper component='section' withBorder p={{ base: 'md', sm: 'lg' }} aria-labelledby={headingId}>
      <Group justify='space-between' align='flex-start' gap='sm' wrap='nowrap'>
        <Title
          order={2}
          id={headingId}
          className={classes.name}
          data-paused={!source.enabled || undefined}
        >
          {source.name}
        </Title>
        <SourceStateBadge source={source} />
      </Group>
      <div className={classes.settings}>
        <span className={classes.method}>{FETCH_METHOD_LABELS[source.fetchMethod]}</span>
        <span>取得間隔: {formatInterval(source.fetchIntervalMinutes)}</span>
      </div>
      {source.fetchMethod === 'hacker_news' ? (
        <Text className={classes.target}>{formatSearch(source)}</Text>
      ) : (
        <Text className={`${classes.target} ${classes.url}`} lineClamp={2} title={source.url}>
          {source.url}
        </Text>
      )}
      {source.lastError !== null && (
        <Alert
          role='note'
          color='red'
          icon={<AlertIcon />}
          title='取得に失敗しています'
          mt='md'
          p='sm'
        >
          <Text inherit style={{ overflowWrap: 'anywhere' }}>
            {source.lastError}
            {source.failureCount > 0 && `（相手サイトの失敗が連続${source.failureCount}回）`}
          </Text>
        </Alert>
      )}
      {source.allItemsNew && (
        <Alert
          role='note'
          color='yellow'
          icon={<AlertIcon />}
          title='取りこぼした記事があるかもしれません'
          mt='md'
          p='sm'
        >
          直近の取得で、全件が新着でした
        </Alert>
      )}
      <dl className={classes.results}>
        {resultItems(source).map(({ term, value, empty }) => (
          <div key={term} className={classes.result}>
            <Text component='dt' size='xs' c='dimmed'>
              {term}
            </Text>
            <Text component='dd' size='sm' m={0} c={empty ? 'dimmed' : undefined}>
              {value}
            </Text>
          </div>
        ))}
      </dl>
      <Group gap='xs'>
        <PendingButton
          variant='default'
          size='xs'
          className={classes.button}
          aria-describedby={headingId}
          pending={running === 'fetch'}
          disabled={running === 'toggle' || source.fetching || !source.enabled}
          onClick={() =>
            void run('fetch', '取得を始められませんでした', () => requestSourceFetch(source.id))
          }
        >
          今すぐ取得
        </PendingButton>
        <PendingButton
          variant='default'
          size='xs'
          className={classes.button}
          aria-describedby={headingId}
          pending={running === 'toggle'}
          disabled={running === 'fetch'}
          onClick={() =>
            void run(
              'toggle',
              source.enabled ? '休止できませんでした' : '再開できませんでした',
              () => updateSource(source.id, { enabled: !source.enabled }),
            )
          }
        >
          {source.enabled ? '休止する' : '再開する'}
        </PendingButton>
        <LinkButton
          href={`/source/${source.id}`}
          variant='subtle'
          c='var(--mantine-color-anchor)'
          size='xs'
          className={classes.button}
          aria-describedby={headingId}
        >
          変更
        </LinkButton>
        <Button
          variant='outline'
          color='red'
          size='xs'
          ml='auto'
          className={`${classes.button} ${classes.delete}`}
          aria-describedby={headingId}
          onClick={() => setDeleting(true)}
        >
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
