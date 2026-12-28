'use client'

import type { ReactNode } from 'react'
import { useState } from 'react'

import { ActionIcon, Alert, Box, Group, Loader, Menu, Paper, Text, Title } from '@mantine/core'
import Link from 'next/link'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { MoreIcon } from '@/components/ui/icons'
import { errorMessage, formatDateTime } from '@/lib/format'

import { requestSourceFetch, updateSource } from '../api/sources'
import { FETCH_METHOD_LABELS, formatInterval, formatSearch } from '../lib/format'
import { isFailing } from '../lib/state'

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
  const [running, setRunning] = useState(false)
  const [menuOpened, setMenuOpened] = useState(false)
  const [deleting, setDeleting] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const headingId = `source-${source.id}`

  const run = async (failure: string, action: () => Promise<Source>) => {
    setRunning(true)
    setError(null)
    try {
      onChange(await action())
    } catch (error) {
      setError(`${failure}: ${errorMessage(error)}`)
    } finally {
      setRunning(false)
    }
  }

  return (
    <Paper
      component='section'
      withBorder
      p='md'
      aria-labelledby={headingId}
      className={classes.item}
      data-failed={isFailing(source) || undefined}
    >
      <Group gap='sm' wrap='nowrap'>
        <Title
          order={2}
          id={headingId}
          className={classes.name}
          data-paused={!source.enabled || undefined}
        >
          {source.name}
        </Title>
        <SourceStateBadge source={source} />
        <Menu
          position='bottom-end'
          width={200}
          opened={menuOpened}
          onChange={(opened) => setMenuOpened(opened && !running)}
        >
          <Menu.Target>
            {/* loading は disabled になり、メニューを閉じたあとのキーボードの位置が失われる。 */}
            <ActionIcon
              variant='subtle'
              color='gray'
              className={classes.more}
              aria-disabled={running || undefined}
              aria-label={`${source.name}の操作`}
            >
              {running ? (
                <Loader size='xs' color='currentColor' aria-hidden='true' />
              ) : (
                <MoreIcon />
              )}
            </ActionIcon>
          </Menu.Target>
          <Menu.Dropdown>
            <Menu.Item
              className={classes.menuItem}
              disabled={source.fetching || !source.enabled}
              onClick={() =>
                void run('取得を始められませんでした', () => requestSourceFetch(source.id))
              }
            >
              今すぐ取得
            </Menu.Item>
            <Menu.Item
              className={classes.menuItem}
              onClick={() =>
                void run(source.enabled ? '休止できませんでした' : '再開できませんでした', () =>
                  updateSource(source.id, { enabled: !source.enabled }),
                )
              }
            >
              {source.enabled ? '休止する' : '再開する'}
            </Menu.Item>
            <Menu.Item component={Link} href={`/source/${source.id}`} className={classes.menuItem}>
              変更
            </Menu.Item>
            <Menu.Divider />
            <Menu.Item
              className={`${classes.menuItem} ${classes.delete}`}
              onClick={() => setDeleting(true)}
            >
              削除
            </Menu.Item>
          </Menu.Dropdown>
        </Menu>
      </Group>
      <div className={classes.settings}>
        <span className={classes.method}>{FETCH_METHOD_LABELS[source.fetchMethod]}</span>
        <span>取得間隔: {formatInterval(source.fetchIntervalMinutes)}</span>
      </div>
      {source.fetchMethod === 'hacker_news' ? (
        <Text className={classes.target}>{formatSearch(source)}</Text>
      ) : (
        <Text className={`${classes.target} ${classes.url}`} lineClamp={1} title={source.url}>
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
            <Text component='dt' inherit c='dimmed'>
              {term}
            </Text>
            <Text component='dd' inherit m={0} c={empty ? 'dimmed' : undefined}>
              {value}
            </Text>
          </div>
        ))}
      </dl>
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
