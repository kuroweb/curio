import type { ReactNode } from 'react'

import { Text } from '@mantine/core'

import classes from './Excerpt.module.css'

interface Props {
  full?: boolean
  children: ReactNode
}

export function Excerpt({ full = false, children }: Props) {
  return (
    <Text component='blockquote' lineClamp={full ? undefined : 3} className={classes.excerpt}>
      {children}
    </Text>
  )
}
