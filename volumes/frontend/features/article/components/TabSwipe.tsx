import { useRef, useState } from 'react'
import type { ReactNode, TransitionEvent } from 'react'

import { useDrag, useReducedMotion } from '@mantine/hooks'

import classes from './TabSwipe.module.css'

const SWIPE_DISTANCE_PX = 50
// これより短い動きは、タップか縦のスクロールの始まりかもしれないので、一覧を動かさない。
const DRAG_START_PX = 10
const EDGE_RESISTANCE = 8

interface Props {
  // 左へのスワイプで次へ、右へのスワイプで前へ移る順。null は「すべて」。
  tabIds: (number | null)[]
  value: number | null
  onChange: (value: number | null) => void
  // 一覧の幅に対する、横に動かした割合。左へ動かすと負になる。
  onDrag: (ratio: number) => void
  onRelease: (switched: boolean) => void
  // 切り替わり、前の一覧が見えなくなったとき。
  onSwitched: () => void
  children: ReactNode
}

interface Motion {
  x?: string
  phase?: 'back' | 'leave' | 'enter-from-left' | 'enter-from-right'
  // 滑って出ていく、切り替える前の一覧。
  leaving?: ReactNode
}

export function TabSwipe({
  tabIds,
  value,
  onChange,
  onDrag,
  onRelease,
  onSwitched,
  children,
}: Props) {
  const listRef = useRef<HTMLDivElement>(null)
  const [motion, setMotion] = useState<Motion>({})
  const reducedMotion = useReducedMotion()
  const { ref } = useDrag<HTMLDivElement>(
    ({ event, movement: [x], xy, initial, last, canceled, cancel }) => {
      if (event.pointerType !== 'touch') {
        cancel()
        return
      }
      const index = tabIds.indexOf(value)
      // 拡大している間は、表示する位置を動かすつもりの操作とみなす。
      const zoomed = (window.visualViewport?.scale ?? 1) > 1
      const movable = index !== -1 && !zoomed
      const next = movable ? tabIds[index + (x < 0 ? 1 : -1)] : undefined

      if (!last) {
        if (reducedMotion || !movable || !listRef.current) return
        onDrag(x / listRef.current.offsetWidth)
        setMotion({ x: `${next === undefined ? x / EDGE_RESISTANCE : x}px` })
        return
      }
      const switched =
        !canceled &&
        Math.abs(x) >= SWIPE_DISTANCE_PX &&
        Math.abs(x) > Math.abs(xy[1] - initial[1]) &&
        next !== undefined
      onRelease(switched)
      if (!switched) {
        setMotion({ phase: 'back' })
        return
      }
      onChange(next)
      if (reducedMotion) onSwitched()
      else setMotion({ x: x < 0 ? '-100%' : '100%', phase: 'leave', leaving: children })
    },
    { axis: 'lock', threshold: DRAG_START_PX, enabled: motion.phase !== 'leave' },
  )

  const handleTransitionEnd = (event: TransitionEvent) => {
    if (event.target !== event.currentTarget || motion.phase !== 'leave') return
    setMotion({ phase: motion.x === '-100%' ? 'enter-from-right' : 'enter-from-left' })
    onSwitched()
  }

  return (
    <div ref={ref} className={classes.area}>
      <div
        ref={listRef}
        className={classes.list}
        style={{ transform: motion.x && `translateX(${motion.x})` }}
        data-phase={motion.phase}
        onTransitionEnd={handleTransitionEnd}
      >
        {motion.leaving ?? children}
      </div>
    </div>
  )
}
