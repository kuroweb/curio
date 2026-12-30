import type { ReactNode } from 'react'

import { useDrag } from '@mantine/hooks'

import classes from './FieldSwipe.module.css'

const SWIPE_DISTANCE_PX = 50

interface Props {
  // 左へのスワイプで次へ、右へのスワイプで前へ移る順。null は分野の指定なし。
  fieldIds: (number | null)[]
  value: number | null
  onChange: (value: number | null) => void
  children: ReactNode
}

export function FieldSwipe({ fieldIds, value, onChange, children }: Props) {
  const { ref } = useDrag<HTMLDivElement>(
    ({ event, movement: [x, y], last, canceled, cancel }) => {
      if (event.pointerType !== 'touch') {
        cancel()
        return
      }
      if (!last || canceled) return
      // 拡大している間は、表示する位置を動かすつもりの操作とみなす。
      if (window.visualViewport && window.visualViewport.scale > 1) return
      if (Math.abs(x) < SWIPE_DISTANCE_PX || Math.abs(x) <= Math.abs(y)) return

      const index = fieldIds.indexOf(value)
      const next = index === -1 ? undefined : fieldIds[index + (x < 0 ? 1 : -1)]
      if (next !== undefined) onChange(next)
    },
    { threshold: SWIPE_DISTANCE_PX },
  )

  return (
    <div ref={ref} className={classes.area}>
      {children}
    </div>
  )
}
