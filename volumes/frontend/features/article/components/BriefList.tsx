'use client'

import { useEffect, useRef, useState } from 'react'

import { Button } from '@mantine/core'

import { readSnapshot, useSnapshot } from '@/lib/returnPosition'

import classes from './EditionView.module.css'
import { TopicItem } from './TopicItem'

import type { EditionTopic } from '../api/types'
import type { ChangeArticle } from '../lib/change'

const INITIAL_COUNT = 10

interface Props {
  topics: EditionTopic[]
  readingOrder: EditionTopic[]
  issuedOn: string
  onChange: ChangeArticle
}

export function BriefList({ topics, readingOrder, issuedOn, onChange }: Props) {
  const name = `briefs-${issuedOn}`
  const [expanded, setExpanded] = useState(() => readSnapshot<boolean>(name) ?? false)
  useSnapshot(name, expanded)
  const firstAddedRef = useRef<HTMLLIElement>(null)
  const shown = expanded ? topics : topics.slice(0, INITIAL_COUNT)
  const rest = topics.length - shown.length

  // 押したボタンは消えるので、キーボードの位置を足した話題の先頭に合わせる。
  useEffect(() => {
    if (!expanded) return
    firstAddedRef.current
      ?.querySelector<HTMLElement>('[data-reading-item]')
      ?.focus({ preventScroll: true })
  }, [expanded])

  return (
    <>
      <ul className={classes.grid}>
        {shown.map((topic, index) => (
          <li key={topic.id} ref={index === INITIAL_COUNT ? firstAddedRef : undefined}>
            <TopicItem topic={topic} readingOrder={readingOrder} onChange={onChange} />
          </li>
        ))}
      </ul>
      {rest > 0 && (
        <Button variant='default' fullWidth mt='md' onClick={() => setExpanded(true)}>
          その他の話題をあと{rest}件見る
        </Button>
      )}
    </>
  )
}
