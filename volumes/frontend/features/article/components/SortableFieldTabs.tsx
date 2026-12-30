import { useEffect, useRef, useState } from 'react'
import type { KeyboardEvent } from 'react'

import { ActionIcon, Text } from '@mantine/core'
import { useDrag } from '@mantine/hooks'

import { GripIcon, RemoveCircleIcon } from '@/components/ui/icons'

import { tileColorClass } from '../lib/tileColor'

import classes from './FieldTabEditor.module.css'

import type { Field } from '../api/types'

// 上の題名と下の「保存する」に隠れる前に、画面を送り始める。
const SCROLL_EDGE_PX = 110
const SCROLL_STEP_PX = 6

interface Props {
  fields: Field[]
  onReorder: (from: number, to: number) => void
  onRemove: (id: number) => void
}

interface Gesture {
  from: number
  // 一覧の上端から、つまんだ位置までの距離。
  grabbedAt: number
  pointerY: number
}

interface Drag {
  from: number
  to: number
  y: number
}

function measure(list: HTMLElement, { from, grabbedAt, pointerY }: Gesture): Drag {
  const { top, height } = list.getBoundingClientRect()
  const rowHeight = height / list.children.length
  // 先頭の「すべて」の行より上と、最後の行より下へは動かさない。
  const lowest = list.children.length - 2 - from
  const y = Math.min(Math.max(pointerY - top - grabbedAt, -from * rowHeight), lowest * rowHeight)
  return { from, to: from + Math.round(y / rowHeight), y }
}

export function SortableFieldTabs({ fields, onReorder, onRemove }: Props) {
  const listRef = useRef<HTMLUListElement>(null)
  const gestureRef = useRef<Gesture>({ from: 0, grabbedAt: 0, pointerY: 0 })
  const [drag, setDrag] = useState<Drag | null>(null)
  const dragging = drag !== null

  // 指を止めていても画面を送り続けるので、指の動きではなく、描画のたびに位置を決める。
  useEffect(() => {
    const list = listRef.current
    const scroller = list?.closest('[role=dialog]')
    if (!dragging || !list || !scroller) return

    let frame = 0
    const follow = () => {
      const { pointerY } = gestureRef.current
      const { top, bottom } = scroller.getBoundingClientRect()
      const next = measure(list, gestureRef.current)
      if (pointerY < top + SCROLL_EDGE_PX && next.to > 0) scroller.scrollTop -= SCROLL_STEP_PX
      if (pointerY > bottom - SCROLL_EDGE_PX && next.to < list.children.length - 2)
        scroller.scrollTop += SCROLL_STEP_PX
      setDrag(measure(list, gestureRef.current))
      frame = requestAnimationFrame(follow)
    }
    frame = requestAnimationFrame(follow)
    return () => cancelAnimationFrame(frame)
  }, [dragging])

  const handleDrag = (
    index: number,
    { xy: [, pointerY], first, last, canceled }: useDrag.State,
  ) => {
    const list = listRef.current
    if (!list) return
    if (first) {
      const grabbedAt = pointerY - list.getBoundingClientRect().top
      gestureRef.current = { from: index, grabbedAt, pointerY }
      setDrag({ from: index, to: index, y: 0 })
      return
    }
    gestureRef.current.pointerY = pointerY
    if (!last) return
    setDrag(null)
    if (!canceled) onReorder(index, measure(list, gestureRef.current).to)
  }

  return (
    <ul
      ref={listRef}
      aria-label='出しているタグ'
      className={classes.rows}
      data-dragging={dragging || undefined}
    >
      <li className={classes.row}>
        <span className={classes.blank} />
        <span className={`${classes.mark} ${classes.all}`} />
        <span className={classes.name}>すべて</span>
        <Text size='sm' c='dimmed'>
          いつも先頭
        </Text>
      </li>
      {fields.map((field, index) => (
        <SortableRow
          key={field.id}
          field={field}
          offset={drag && offset(drag, index)}
          dragged={drag?.from === index}
          onDrag={(state) => handleDrag(index, state)}
          onMove={(step) => {
            const to = index + step
            if (to >= 0 && to < fields.length) onReorder(index, to)
          }}
          onRemove={() => onRemove(field.id)}
        />
      ))}
    </ul>
  )
}

function offset({ from, to, y }: Drag, index: number): string | null {
  if (index === from) return `${y}px`
  if (index > from && index <= to) return '-100%'
  if (index < from && index >= to) return '100%'
  return null
}

interface RowProps {
  field: Field
  offset: string | null
  dragged: boolean
  onDrag: (state: useDrag.State) => void
  onMove: (step: -1 | 1) => void
  onRemove: () => void
}

function SortableRow({ field, offset, dragged, onDrag, onMove, onRemove }: RowProps) {
  const { ref } = useDrag<HTMLButtonElement>(onDrag)

  const handleKeyDown = (event: KeyboardEvent) => {
    if (event.key !== 'ArrowUp' && event.key !== 'ArrowDown') return
    event.preventDefault()
    onMove(event.key === 'ArrowUp' ? -1 : 1)
  }

  return (
    <li
      className={classes.row}
      style={{ transform: offset === null ? undefined : `translateY(${offset})` }}
      data-dragged={dragged || undefined}
    >
      <ActionIcon
        size={44}
        variant='subtle'
        color='danger'
        aria-label={`${field.name}を外す`}
        onClick={onRemove}
      >
        <RemoveCircleIcon />
      </ActionIcon>
      <span className={`${classes.mark} ${tileColorClass(field.id)}`} />
      <span className={classes.name}>{field.name}</span>
      <ActionIcon
        ref={ref}
        size={44}
        variant='subtle'
        color='gray'
        className={classes.grip}
        aria-label={`${field.name}を並び替える（上下の矢印キー）`}
        onKeyDown={handleKeyDown}
      >
        <GripIcon />
      </ActionIcon>
    </li>
  )
}
