import './globals.css'

import type { ReactNode } from 'react'

import { NuqsAdapter } from 'nuqs/adapters/next/app'

import { Header } from '@/components/layouts/Header'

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
    <html lang='ja'>
      <body className='min-h-svh'>
        <NuqsAdapter>
          <Header />
          <main
            id='main'
            tabIndex={-1}
            className='mx-auto max-w-3xl px-4 pt-6 pb-28 outline-none sm:px-6 sm:pt-8 sm:pb-16'
          >
            {children}
          </main>
        </NuqsAdapter>
      </body>
    </html>
  )
}
