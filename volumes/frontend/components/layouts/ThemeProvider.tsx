'use client'

import type { ReactNode } from 'react'

import { MantineProvider } from '@mantine/core'

import { cssVariablesResolver, theme } from '@/lib/theme'

export function ThemeProvider({ children }: { children: ReactNode }) {
  return (
    <MantineProvider
      theme={theme}
      cssVariablesResolver={cssVariablesResolver}
      defaultColorScheme='auto'
    >
      {children}
    </MantineProvider>
  )
}
