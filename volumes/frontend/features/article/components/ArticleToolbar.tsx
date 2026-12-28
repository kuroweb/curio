'use client'

import type { ReactNode } from 'react'

import { useScrollDirection, useWindowScroll } from '@mantine/hooks'

import classes from './ArticleToolbar.module.css'

// 読み進める間は隠し、少し上に動かすと、読んでいる途中でも出す。
export function ArticleToolbar({ children }: { children: ReactNode }) {
  const [{ y }] = useWindowScroll()
  const direction = useScrollDirection()

  return (
    <div
      className={classes.toolbar}
      data-hidden={(y > 120 && direction === 'down') || undefined}
      data-floating={y > 0 || undefined}
    >
      {children}
    </div>
  )
}
