import { VisuallyHidden } from '@mantine/core'

import { FlagIcon } from '@/components/ui/icons'

import classes from './Reason.module.css'

export function Reason({ children }: { children: string }) {
  return (
    <div className={classes.reason}>
      <FlagIcon />
      <div>
        <VisuallyHidden>重要と見た理由: </VisuallyHidden>
        {children}
      </div>
    </div>
  )
}
