'use client'

import { useEffect, useRef } from 'react'
import type { ReactNode } from 'react'

import { Tabs } from '@mantine/core'

import { tileColorClass } from '../lib/tileColor'

import classes from './FieldTabs.module.css'

import type { Field } from '../api/types'

const ALL = 'all'

interface Props {
  fields: Field[] | null
  value: number | null
  onChange: (value: number | null) => void
  children: ReactNode
}

function colorClass(id: number | null): string {
  return id === null ? classes.all : tileColorClass(id)
}

export function FieldTabs({ fields, value, onChange, children }: Props) {
  const rootRef = useRef<HTMLDivElement>(null)
  const listRef = useRef<HTMLDivElement>(null)
  const current = value === null ? ALL : String(value)
  const loaded = fields !== null

  // scrollIntoView は、上に固定した列では、画面も縦に動かす。
  useEffect(() => {
    const list = listRef.current
    const tab = list?.querySelector<HTMLElement>('[aria-selected=true]')
    if (!list || !tab) return
    list.scrollLeft = tab.offsetLeft - (list.clientWidth - tab.offsetWidth) / 2
  }, [current, loaded])

  const change = (next: string | null) => {
    const top = rootRef.current?.getBoundingClientRect().top ?? 0
    if (top < 0) window.scrollTo(0, window.scrollY + top)
    onChange(next === null || next === ALL ? null : Number(next))
  }

  return (
    <Tabs ref={rootRef} value={current} onChange={change}>
      <Tabs.List
        ref={listRef}
        aria-label='分野のタブ'
        className={`${classes.list} ${colorClass(value)}`}
      >
        <Tabs.Tab value={ALL} className={`${classes.tab} ${colorClass(null)}`}>
          すべて
        </Tabs.Tab>
        {fields?.map(({ id, name }) => (
          <Tabs.Tab key={id} value={String(id)} className={`${classes.tab} ${colorClass(id)}`}>
            {name}
          </Tabs.Tab>
        ))}
      </Tabs.List>
      <Tabs.Panel value={current}>{children}</Tabs.Panel>
    </Tabs>
  )
}
