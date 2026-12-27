import type { ComponentType } from 'react'

import { DarkIcon, DeviceIcon, LightIcon } from '@/components/ui/icons'

import type { MantineColorScheme } from '@mantine/core'

export const COLOR_SCHEMES: { value: MantineColorScheme; label: string; Icon: ComponentType }[] = [
  { value: 'light', label: 'ライト', Icon: LightIcon },
  { value: 'dark', label: 'ダーク', Icon: DarkIcon },
  { value: 'auto', label: '端末の設定に合わせる', Icon: DeviceIcon },
]
