import type { ReactNode } from 'react'

import { Text } from '@mantine/core'

import classes from './Summary.module.css'

interface Props {
  lead?: boolean
  children: ReactNode
}

export function Summary({ lead = false, children }: Props) {
  return (
    <Text className={classes.summary} data-lead={lead || undefined}>
      {children}
    </Text>
  )
}
