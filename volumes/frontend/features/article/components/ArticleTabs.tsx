'use client'

import { useEffect, useImperativeHandle, useRef } from 'react'
import type { ReactNode, Ref } from 'react'

import { Tabs, UnstyledButton } from '@mantine/core'
import { useReducedMotion } from '@mantine/hooks'

import { PencilIcon } from '@/components/ui/icons'

import { tileColorClass } from '../lib/tileColor'

import classes from './ArticleTabs.module.css'

import type { Tab } from '../api/types'

const ALL = 'all'
const SETTLE_MS = 200

export interface ArticleTabsHandle {
  // ratio は、一覧の幅に対する、横に動かした割合。左へ動かすと負になる。
  follow: (ratio: number) => void
  settle: (switched: boolean) => void
  scrollToListTop: () => void
}

interface Following {
  from: number
  to: number
  next: HTMLElement | null
}

interface Props {
  ref: Ref<ArticleTabsHandle>
  tabs: Tab[] | null
  value: number | null
  outsideTabs: boolean
  onChange: (value: number | null) => void
  onEdit: () => void
  filters: ReactNode
  children: ReactNode
}

function colorClass(id: number | null): string {
  return id === null ? classes.all : tileColorClass(id)
}

function centeredLeft(list: HTMLElement, tab: HTMLElement): number {
  const left = tab.offsetLeft - (list.clientWidth - tab.offsetWidth) / 2
  return Math.max(0, Math.min(left, list.scrollWidth - list.clientWidth))
}

// scrollTo の smooth は時間を選べず、一覧の滑りと揃わないので、先に位置を移し、中身を元の位置から滑らせる。
function slideTo(list: HTMLElement, left: number) {
  const before = list.scrollLeft
  list.scrollLeft = left
  const transform = [`translateX(${list.scrollLeft - before}px)`, 'none']
  for (const child of list.children) {
    child.animate({ transform }, { duration: SETTLE_MS, easing: 'ease-out' })
  }
}

function scrollToListTop(bar: HTMLElement | null, panel: HTMLElement | null) {
  const barBottom = bar?.getBoundingClientRect().bottom ?? 0
  const panelTop = panel?.getBoundingClientRect().top ?? 0
  if (panelTop < barBottom) window.scrollTo(0, window.scrollY + panelTop - barBottom)
}

export function ArticleTabs({
  ref,
  tabs,
  value,
  outsideTabs,
  onChange,
  onEdit,
  filters,
  children,
}: Props) {
  const barRef = useRef<HTMLDivElement>(null)
  const panelRef = useRef<HTMLDivElement>(null)
  const listRef = useRef<HTMLDivElement>(null)
  const current = value === null ? ALL : String(value)
  const loaded = tabs !== null
  const reducedMotion = useReducedMotion()
  const positionedRef = useRef(false)
  const followingRef = useRef<Following>(null)

  // 指を動かすたびに描き直さないよう、state を使わず、要素に直接書く。
  useImperativeHandle(
    ref,
    () => ({
      follow: (ratio) => {
        const bar = barRef.current
        const list = listRef.current
        const tab = list?.querySelector('[aria-selected=true]')
        if (!bar || !list || !tab || (ratio === 0 && !followingRef.current)) return

        const following = (followingRef.current ??= { from: list.scrollLeft, to: 0, next: null })
        const next = (
          ratio < 0 ? tab.nextElementSibling : tab.previousElementSibling
        ) as HTMLElement | null
        if (next !== following.next) {
          following.next?.removeAttribute('data-next')
          following.next = next
          if (next) {
            following.to = centeredLeft(list, next)
            bar.style.setProperty(
              '--next-color',
              getComputedStyle(next).getPropertyValue('--tab-color'),
            )
            next.setAttribute('data-next', '')
          }
        }
        const progress = next ? Math.min(Math.abs(ratio), 1) : 0
        bar.setAttribute('data-following', '')
        bar.style.setProperty('--progress', `${progress * 100}%`)
        list.scrollLeft = following.from + (following.to - following.from) * progress
      },
      settle: (switched) => {
        const following = followingRef.current
        const list = listRef.current
        if (!following || !list) return
        followingRef.current = null
        slideTo(list, switched ? following.to : following.from)
        following.next?.removeAttribute('data-next')
        barRef.current?.removeAttribute('data-following')
      },
      scrollToListTop: () => scrollToListTop(barRef.current, panelRef.current),
    }),
    [],
  )

  // scrollIntoView は、上に固定した列では、画面も縦に動かす。
  useEffect(() => {
    // 画面を開いて最初に合わせるときは、動きを付けない。
    const behavior = positionedRef.current && !reducedMotion ? 'smooth' : 'instant'
    positionedRef.current = loaded
    const list = listRef.current
    const tab = list?.querySelector<HTMLElement>('[aria-selected=true]')
    if (!list || !tab) return
    list.scrollTo({ left: centeredLeft(list, tab), behavior })
  }, [current, loaded, reducedMotion])

  const change = (next: string | null) => {
    // 選ばれているタブを押しても、一覧は替わらない。
    if (next === current) scrollToListTop(barRef.current, panelRef.current)
    else onChange(next === null || next === ALL ? null : Number(next))
  }

  return (
    <Tabs value={current} onChange={change}>
      {filters}
      <div
        ref={barRef}
        className={`${classes.bar} ${outsideTabs ? classes.none : colorClass(value)}`}
      >
        <div ref={listRef} className={classes.scroller}>
          <Tabs.List aria-label='記事のタブ' className={classes.list}>
            {/* 選ばれたタブがないと、Mantine はどのタブにもキーボードで移れなくする。 */}
            <Tabs.Tab
              value={ALL}
              className={`${classes.tab} ${colorClass(null)}`}
              tabIndex={outsideTabs ? 0 : undefined}
            >
              すべて
            </Tabs.Tab>
            {tabs?.map(({ id, name }) => (
              <Tabs.Tab key={id} value={String(id)} className={`${classes.tab} ${colorClass(id)}`}>
                {name}
              </Tabs.Tab>
            ))}
          </Tabs.List>
          {loaded && (
            <UnstyledButton className={classes.edit} aria-label='タブを編集' onClick={onEdit}>
              <PencilIcon />
            </UnstyledButton>
          )}
        </div>
      </div>
      <Tabs.Panel ref={panelRef} value={current} pt='md'>
        {children}
      </Tabs.Panel>
    </Tabs>
  )
}
