'use client'

import { useEffect, useRef, useState } from 'react'

import { Alert, Anchor, Stack } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { LinkButton } from '@/components/ui/LinkButton'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { Notice } from '@/components/ui/Notice'
import { usePolledData } from '@/lib/usePolledData'

import { fetchSources } from '../api/sources'
import { isFailing } from '../lib/state'

import { AlertIcon } from './SourceIcons'
import { SourceItem } from './SourceItem'
import classes from './SourceList.module.css'

import type { Source } from '../api/types'

const REFRESH_INTERVAL_MS = 5_000

export function SourceList() {
  const { data: sources, error, refresh, update } = usePolledData(fetchSources, REFRESH_INTERVAL_MS)
  const [deletedName, setDeletedName] = useState<string | null>(null)
  const deletedRef = useRef<HTMLDivElement>(null)

  useEffect(() => {
    if (deletedName !== null) deletedRef.current?.focus()
  }, [deletedName])

  const replace = (updated: Source) =>
    update((current) => current.map((source) => (source.id === updated.id ? updated : source)))

  const remove = (deleted: Source) => {
    update((current) => current.filter((source) => source.id !== deleted.id))
    setDeletedName(deleted.name)
  }

  const failing = sources?.filter(isFailing) ?? []

  return (
    <Stack gap='sm'>
      {error !== null && (
        <ErrorAlert message={`情報源を読み込めません: ${error}`} onRetry={() => void refresh()} />
      )}
      {deletedName !== null && (
        <Alert
          ref={deletedRef}
          tabIndex={-1}
          role='status'
          color='green'
          withCloseButton
          closeButtonLabel='閉じる'
          onClose={() => setDeletedName(null)}
          style={{ overflowWrap: 'anywhere' }}
        >
          「{deletedName}」を削除しました
        </Alert>
      )}
      {failing.length > 0 && (
        <Alert role='note' color='red' icon={<AlertIcon />} title='取得に失敗している情報源' p='sm'>
          <div className={classes.failures}>
            {failing.map(({ id, name }) => (
              <Anchor key={id} href={`#source-${id}`} inherit className={classes.failing}>
                {name}
              </Anchor>
            ))}
          </div>
        </Alert>
      )}
      {sources === null && error === null && <ListSkeleton />}
      {sources?.length === 0 && (
        <Notice
          title='情報源はまだ登録されていません'
          description='RSS か Atom の URL か、Hacker News の検索条件を登録すると、記事を定期的に集めます。'
        >
          <LinkButton href='/source/new'>最初の情報源を登録する</LinkButton>
        </Notice>
      )}
      {sources?.map((source) => (
        <SourceItem key={source.id} source={source} onChange={replace} onDelete={remove} />
      ))}
    </Stack>
  )
}
