import { Text } from '@mantine/core'

import classes from './Excerpt.module.css'

export function Excerpt({ children }: { children: string }) {
  return (
    <Text component='blockquote' lineClamp={3} className={classes.excerpt}>
      {children}
    </Text>
  )
}
