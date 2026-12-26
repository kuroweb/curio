import { render, screen } from '@testing-library/react'
import { expect, test, vi } from 'vitest'

import { StatusPanel } from '@/features/status/components/StatusPanel'
import { formatDateTime } from '@/lib/format'
import type { components } from '@/types/api-schema'

function stubStatus(body: components['schemas']['Status.Status'], status = 200) {
  vi.stubGlobal(
    'fetch',
    vi.fn(async () => Response.json(body, { status })),
  )
}

test('worker が動いていることと、最後に処理した時刻を表示すること', async () => {
  const processedAt = new Date().toISOString()
  stubStatus({ database: 'ok', worker_last_processed_at: processedAt })

  render(<StatusPanel />)

  expect(await screen.findByText('接続できています')).toBeInTheDocument()
  expect(screen.getByText('取得の処理（worker）')).toBeInTheDocument()
  expect(screen.getByText('動いています')).toBeInTheDocument()
  expect(screen.getByText(`最後に処理した時刻: ${formatDateTime(processedAt)}`)).toBeInTheDocument()
})

test('worker が3分を超えて処理していなければ、止まっている可能性を表示すること', async () => {
  const processedAt = new Date(Date.now() - 181_000).toISOString()
  stubStatus({ database: 'ok', worker_last_processed_at: processedAt })

  render(<StatusPanel />)

  expect(await screen.findByText('止まっている可能性があります')).toBeInTheDocument()
})

test('worker がまだ処理していないことを表示すること', async () => {
  stubStatus({ database: 'ok', worker_last_processed_at: null })

  render(<StatusPanel />)

  expect(await screen.findByText('まだ処理していません')).toBeInTheDocument()
})

test('503 のときは DB に接続できないことを表示すること', async () => {
  stubStatus({ database: 'unavailable', worker_last_processed_at: null }, 503)

  render(<StatusPanel />)

  expect(await screen.findByText('接続できません')).toBeInTheDocument()
  expect(screen.getByText('確認できません')).toBeInTheDocument()
})

test('API がエラーを返したら接続できないことを表示すること', async () => {
  vi.stubGlobal(
    'fetch',
    vi.fn(async () => new Response('Bad Gateway', { status: 502 })),
  )

  render(<StatusPanel />)

  expect(await screen.findByRole('alert')).toHaveTextContent('API に接続できません')
})

test('503 でも想定外の例外なら API に接続できないことを表示すること', async () => {
  const error = { code: 503, message: 'Internal Server Error.', details: [] }
  vi.stubGlobal(
    'fetch',
    vi.fn(async () => Response.json({ error }, { status: 503 })),
  )

  render(<StatusPanel />)

  expect(await screen.findByRole('alert')).toHaveTextContent('API に接続できません')
})
