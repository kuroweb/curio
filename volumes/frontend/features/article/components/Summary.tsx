import { Text } from '@mantine/core'

import classes from './Summary.module.css'

interface Props {
  lead?: boolean
  children: string
}

export function Summary({ lead = false, children }: Props) {
  return (
    <Text className={classes.summary} data-lead={lead || undefined}>
      {children}
    </Text>
  )
}
