import { useState } from 'react'

import { SegmentedControl, Tooltip, useMantineColorScheme, VisuallyHidden } from '@mantine/core'
import { useMounted } from '@mantine/hooks'

import classes from './ColorSchemeControl.module.css'
import { COLOR_SCHEMES } from './colorSchemes'

import type { MantineColorScheme } from '@mantine/core'

export function ColorSchemeControl() {
  const { colorScheme, setColorScheme } = useMantineColorScheme()
  // 選んだ値はブラウザにしかない。hydration の前に出すと、サーバーで作った HTML と食い違う。
  const mounted = useMounted()
  // フォーカスは Tooltip の外の input に当たるので、Tooltip だけではキーボードの操作で名前が出ない。
  const [focused, setFocused] = useState<string | null>(null)

  return (
    <SegmentedControl<MantineColorScheme | ''>
      aria-label='配色'
      fullWidth
      mt='auto'
      data={COLOR_SCHEMES.map(({ value, label, Icon }) => ({
        value,
        label: (
          <Tooltip label={label} opened={focused === value || undefined}>
            <span className={classes.option}>
              <Icon />
              <VisuallyHidden>{label}</VisuallyHidden>
            </span>
          </Tooltip>
        ),
      }))}
      value={mounted ? colorScheme : ''}
      onChange={(value) => value !== '' && setColorScheme(value)}
      onFocus={({ target }) =>
        target instanceof HTMLInputElement &&
        target.matches(':focus-visible') &&
        setFocused(target.value)
      }
      onBlur={() => setFocused(null)}
      classNames={{ label: classes.label }}
    />
  )
}
