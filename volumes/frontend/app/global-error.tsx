'use client'

import './globals.css'

import ErrorPage from './error'

export default function GlobalError({ retry }: { retry: () => void }) {
  return (
    <html lang='ja'>
      <body className='min-h-svh'>
        <title>エラー | curio</title>
        <main>
          <ErrorPage retry={retry} />
        </main>
      </body>
    </html>
  )
}
