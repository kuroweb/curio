import { useId } from 'react'

import { Menu, useMantineColorScheme } from '@mantine/core'

import { CheckIcon } from '@/components/ui/icons'

import classes from './AppLayout.module.css'
import { COLOR_SCHEMES } from './colorSchemes'

export function ColorSchemeMenuItems() {
  const { colorScheme, setColorScheme } = useMantineColorScheme()
  const labelId = useId()

  return (
    <div role='group' aria-labelledby={labelId}>
      <Menu.Label id={labelId}>配色</Menu.Label>
      {COLOR_SCHEMES.map(({ value, label }) => (
        <Menu.RadioItem
          key={value}
          value={value}
          checked={value === colorScheme}
          checkIcon={<CheckIcon />}
          closeMenuOnClick
          onChange={() => setColorScheme(value)}
          classNames={{ item: classes.menuItem, itemIndicator: classes.menuItemIndicator }}
        >
          {label}
        </Menu.RadioItem>
      ))}
    </div>
  )
}
