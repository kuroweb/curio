import './globals.css'
import '@mantine/core/styles.layer.css'

import type { ReactNode } from 'react'

import { ColorSchemeScript, mantineHtmlProps } from '@mantine/core'
import { NuqsAdapter } from 'nuqs/adapters/next/app'

import { AppLayout } from '@/components/layouts/AppLayout'
import { ThemeProvider } from '@/components/layouts/ThemeProvider'

import type { Metadata, Viewport } from 'next'

export const metadata: Metadata = {
  title: { template: '%s | curio', default: 'curio' },
  description: '興味のある情報を集めて選別する',
}

export const viewport: Viewport = {
  colorScheme: 'light dark',
  viewportFit: 'cover',
}

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang='ja' {...mantineHtmlProps}>
      <head>
        <ColorSchemeScript defaultColorScheme='auto' />
      </head>
      <body>
        <ThemeProvider>
          <NuqsAdapter>
            <AppLayout>{children}</AppLayout>
          </NuqsAdapter>
        </ThemeProvider>
      </body>
    </html>
  )
}
