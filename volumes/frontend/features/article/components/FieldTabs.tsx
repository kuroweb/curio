'use client'

import { useEffect, useRef } from 'react'
import type { ReactNode } from 'react'

import { Tabs } from '@mantine/core'
import { useReducedMotion } from '@mantine/hooks'

import { tileColorClass } from '../lib/tileColor'

import classes from './FieldTabs.module.css'

import type { Field } from '../api/types'

const ALL = 'all'

interface Props {
  fields: Field[] | null
  value: number | null
  outsideTabs: boolean
  onChange: (value: number | null) => void
  action: ReactNode
  filters: ReactNode
  children: ReactNode
}

function colorClass(id: number | null): string {
  return id === null ? classes.all : tileColorClass(id)
}

export function FieldTabs({
  fields,
  value,
  outsideTabs,
  onChange,
  action,
  filters,
  children,
}: Props) {
  const barRef = useRef<HTMLDivElement>(null)
  const panelRef = useRef<HTMLDivElement>(null)
  const listRef = useRef<HTMLDivElement>(null)
  const current = value === null ? ALL : String(value)
  const loaded = fields !== null
  const reducedMotion = useReducedMotion()
  const positionedRef = useRef(false)

  // scrollIntoView は、上に固定した列では、画面も縦に動かす。
  useEffect(() => {
    // 画面を開いて最初に合わせるときは、動きを付けない。
    const behavior = positionedRef.current && !reducedMotion ? 'smooth' : 'instant'
    positionedRef.current = loaded
    const list = listRef.current
    const tab = list?.querySelector<HTMLElement>('[aria-selected=true]')
    if (!list || !tab) return
    list.scrollTo({ left: tab.offsetLeft - (list.clientWidth - tab.offsetWidth) / 2, behavior })
  }, [current, loaded, reducedMotion])

  const change = (next: string | null) => {
    const barBottom = barRef.current?.getBoundingClientRect().bottom ?? 0
    const panelTop = panelRef.current?.getBoundingClientRect().top ?? 0
    if (panelTop < barBottom) window.scrollTo(0, window.scrollY + panelTop - barBottom)
    onChange(next === null || next === ALL ? null : Number(next))
  }

  return (
    <Tabs value={current} onChange={change} className={classes.root}>
      {filters}
      <div
        ref={barRef}
        className={`${classes.bar} ${outsideTabs ? classes.none : colorClass(value)}`}
      >
        <Tabs.List ref={listRef} aria-label='分野のタブ' className={classes.list}>
          {/* 選ばれたタブがないと、Mantine はどのタブにもキーボードで移れなくする。 */}
          <Tabs.Tab
            value={ALL}
            className={`${classes.tab} ${colorClass(null)}`}
            tabIndex={outsideTabs ? 0 : undefined}
          >
            すべて
          </Tabs.Tab>
          {fields?.map(({ id, name }) => (
            <Tabs.Tab key={id} value={String(id)} className={`${classes.tab} ${colorClass(id)}`}>
              {name}
            </Tabs.Tab>
          ))}
        </Tabs.List>
        {action}
      </div>
      <Tabs.Panel ref={panelRef} value={current} pt='md'>
        {children}
      </Tabs.Panel>
    </Tabs>
  )
}
