'use client'

import './globals.css'
import '@mantine/core/styles.layer.css'

import { ColorSchemeScript, mantineHtmlProps } from '@mantine/core'

import { ThemeProvider } from '@/components/layouts/ThemeProvider'

import ErrorPage from './error'

export default function GlobalError({ retry }: { retry: () => void }) {
  return (
    <html lang='ja' {...mantineHtmlProps}>
      <head>
        <ColorSchemeScript defaultColorScheme='auto' />
      </head>
      <body>
        <title>エラー | curio</title>
        <ThemeProvider>
          <main>
            <ErrorPage retry={retry} />
          </main>
        </ThemeProvider>
      </body>
    </html>
  )
}
