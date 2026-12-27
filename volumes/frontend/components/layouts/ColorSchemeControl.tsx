import { SegmentedControl, Tooltip, useMantineColorScheme, VisuallyHidden } from '@mantine/core'
import { useMounted } from '@mantine/hooks'

import classes from './ColorSchemeControl.module.css'
import { COLOR_SCHEMES } from './colorSchemes'

import type { MantineColorScheme } from '@mantine/core'

const OPTIONS = COLOR_SCHEMES.map(({ value, label, Icon }) => ({
  value,
  label: (
    <Tooltip label={label}>
      <span className={classes.option}>
        <Icon />
        <VisuallyHidden>{label}</VisuallyHidden>
      </span>
    </Tooltip>
  ),
}))

export function ColorSchemeControl() {
  const { colorScheme, setColorScheme } = useMantineColorScheme()
  // 選んだ値はブラウザにしかない。hydration の前に出すと、サーバーで作った HTML と食い違う。
  const mounted = useMounted()

  return (
    <SegmentedControl<MantineColorScheme | ''>
      aria-label='配色'
      fullWidth
      mt='auto'
      data={OPTIONS}
      value={mounted ? colorScheme : ''}
      onChange={(value) => value !== '' && setColorScheme(value)}
      classNames={{ label: classes.label }}
    />
  )
}
