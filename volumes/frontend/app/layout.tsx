import './globals.css'

import type { ReactNode } from 'react'

import { Header } from '@/components/layouts/Header'

import type { Metadata } from 'next'

export const metadata: Metadata = {
  title: 'curio',
}

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang='ja'>
      <body>
        <Header />
        {children}
      </body>
    </html>
  )
}
