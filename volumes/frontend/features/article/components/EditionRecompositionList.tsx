'use client'

import { useEffect, useRef, useState } from 'react'

import { Anchor, Badge, Button, Group, Paper, Text } from '@mantine/core'
import Link from 'next/link'

import { formatDateTime, formatDay } from '@/lib/format'

import { EDITION_PATH } from '../lib/path'

import classes from './EditionRecompositionList.module.css'

import type { EditionRecomposition, EditionRecompositionStatus } from '../api/types'

const INITIAL_COUNT = 3

const STATES: Record<EditionRecompositionStatus, { label: string; color: string }> = {
  queued: { label: '順番待ち', color: 'gray' },
  running: { label: '実行中', color: 'gray' },
  succeeded: { label: '成功', color: 'green' },
  failed: { label: '失敗', color: 'red' },
}

export function EditionRecompositionList({
  recompositions,
}: {
  recompositions: EditionRecomposition[]
}) {
  const [expanded, setExpanded] = useState(false)
  const firstAddedRef = useRef<HTMLLIElement>(null)
  const shown = expanded ? recompositions : recompositions.slice(0, INITIAL_COUNT)
  const rest = recompositions.length - shown.length

  // 押したボタンは消えるので、キーボードの位置を足した履歴の先頭に合わせる。
  useEffect(() => {
    if (expanded) firstAddedRef.current?.focus({ preventScroll: true })
  }, [expanded])

  if (recompositions.length === 0) return null

  return (
    <>
      <Paper component='ul' withBorder aria-label='組み直しの履歴' className={classes.list}>
        {shown.map(({ id, issuedOn, status, error, createdAt }, index) => (
          <li key={id} ref={index === INITIAL_COUNT ? firstAddedRef : undefined} tabIndex={-1}>
            <Group justify='space-between' gap='xs' p='md'>
              <div>
                {status === 'succeeded' ? (
                  <Anchor component={Link} href={`${EDITION_PATH}/${issuedOn}`} fw={600}>
                    {formatDay(issuedOn)}の紙面
                  </Anchor>
                ) : (
                  <Text fw={600}>{formatDay(issuedOn)}の紙面</Text>
                )}
                <Text size='sm' c='dimmed'>
                  {formatDateTime(createdAt)}に受付
                </Text>
              </div>
              <Badge size='lg' variant='light' color={STATES[status].color}>
                {STATES[status].label}
              </Badge>
              {error !== null && (
                <Text size='sm' c='red' w='100%' style={{ overflowWrap: 'anywhere' }}>
                  {error}
                </Text>
              )}
            </Group>
          </li>
        ))}
      </Paper>
      {rest > 0 && (
        <Button variant='default' onClick={() => setExpanded(true)}>
          組み直しの履歴をあと{rest}件見る
        </Button>
      )}
    </>
  )
}
