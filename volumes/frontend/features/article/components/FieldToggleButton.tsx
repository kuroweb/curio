import type { ReactNode } from 'react'

import { Button } from '@mantine/core'

import classes from './FieldToggleButton.module.css'

interface Props {
  name: string
  selected: boolean
  selectedMark: ReactNode
  disabled?: boolean
  onClick: () => void
}

export function FieldToggleButton({ name, selected, selectedMark, disabled, onClick }: Props) {
  return (
    <Button
      size='xs'
      variant={selected ? 'light' : 'default'}
      className={classes.button}
      leftSection={selected ? selectedMark : <span aria-hidden='true'>＋</span>}
      aria-pressed={selected}
      disabled={disabled}
      onClick={onClick}
    >
      {name}
    </Button>
  )
}
