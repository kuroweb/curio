import { useState } from 'react'
import type { ReactNode, TransitionEvent } from 'react'

import { useDrag, useReducedMotion } from '@mantine/hooks'

import classes from './FieldSwipe.module.css'

const SWIPE_DISTANCE_PX = 50
// これより短い動きは、タップか縦のスクロールの始まりかもしれないので、一覧を動かさない。
const DRAG_START_PX = 10
const EDGE_RESISTANCE = 8

interface Props {
  // 左へのスワイプで次へ、右へのスワイプで前へ移る順。null は分野の指定なし。
  fieldIds: (number | null)[]
  value: number | null
  onChange: (value: number | null) => void
  children: ReactNode
}

interface Motion {
  x?: string
  phase?: 'back' | 'leave' | 'enter-from-left' | 'enter-from-right'
  // 滑り始めたときの分野と、滑って出たあとに移る分野。
  from?: number | null
  next?: number | null
}

export function FieldSwipe({ fieldIds, value, onChange, children }: Props) {
  const [motion, setMotion] = useState<Motion>({})
  const reducedMotion = useReducedMotion()
  const { ref } = useDrag<HTMLDivElement>(
    ({ event, movement: [x], xy, initial, last, canceled, cancel }) => {
      if (event.pointerType !== 'touch') {
        cancel()
        return
      }
      const index = fieldIds.indexOf(value)
      // 拡大している間は、表示する位置を動かすつもりの操作とみなす。
      const zoomed = (window.visualViewport?.scale ?? 1) > 1
      const movable = index !== -1 && !zoomed
      const next = movable ? fieldIds[index + (x < 0 ? 1 : -1)] : undefined

      if (!last) {
        if (reducedMotion || !movable) return
        setMotion({ x: `${next === undefined ? x / EDGE_RESISTANCE : x}px` })
        return
      }
      const switched =
        !canceled &&
        Math.abs(x) >= SWIPE_DISTANCE_PX &&
        Math.abs(x) > Math.abs(xy[1] - initial[1]) &&
        next !== undefined
      if (!switched) setMotion({ phase: 'back' })
      else if (reducedMotion) onChange(next)
      else setMotion({ x: x < 0 ? '-100%' : '100%', phase: 'leave', from: value, next })
    },
    { axis: 'lock', threshold: DRAG_START_PX, enabled: motion.phase !== 'leave' },
  )

  const handleTransitionEnd = (event: TransitionEvent) => {
    if (event.target !== event.currentTarget || motion.next === undefined) return
    setMotion({ phase: motion.x === '-100%' ? 'enter-from-right' : 'enter-from-left' })
    // 滑っている間にタブなどで選ばれた分野を、上書きしない。
    if (motion.from === value) onChange(motion.next)
  }

  return (
    <div ref={ref} className={classes.area}>
      <div
        className={classes.list}
        style={{ transform: motion.x && `translateX(${motion.x})` }}
        data-phase={motion.phase}
        onTransitionEnd={handleTransitionEnd}
      >
        {children}
      </div>
    </div>
  )
}
