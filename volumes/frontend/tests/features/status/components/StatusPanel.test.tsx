import { screen } from '@testing-library/react'
import { expect, test, vi } from 'vitest'

import { StatusPanel } from '@/features/status/components/StatusPanel'
import { formatDateTime, formatDay } from '@/lib/format'
import { render } from '@/tests/render'
import type { components } from '@/types/api-schema'

type Status = components['schemas']['Status.Status']

function stubStatus(attributes: Partial<Status>, status = 200) {
  const body: Status = {
    database: 'ok',
    worker_last_processed_at: null,
    latest_edition: null,
    llm_usage: [],
    ...attributes,
  }
  vi.stubGlobal(
    'fetch',
    vi.fn(async () => Response.json(body, { status })),
  )
}

test('worker が動いていることと、最後に処理した時刻を表示すること', async () => {
  const processedAt = new Date().toISOString()
  stubStatus({ worker_last_processed_at: processedAt })

  render(<StatusPanel />)

  expect(await screen.findByText('接続できています')).toBeInTheDocument()
  expect(screen.getByText('取得の処理（worker）')).toBeInTheDocument()
  expect(screen.getByText('動いています')).toBeInTheDocument()
  expect(screen.getByText(`最後に処理した時刻: ${formatDateTime(processedAt)}`)).toBeInTheDocument()
})

test('worker が3分を超えて処理していなければ、止まっている可能性を表示すること', async () => {
  const processedAt = new Date(Date.now() - 181_000).toISOString()
  stubStatus({ worker_last_processed_at: processedAt })

  render(<StatusPanel />)

  expect(await screen.findByText('止まっている可能性があります')).toBeInTheDocument()
})

test('worker がまだ処理していないことを表示すること', async () => {
  stubStatus({})

  render(<StatusPanel />)

  expect(await screen.findByText('まだ処理していません')).toBeInTheDocument()
})

test.each([
  ['composing', '組んでいます'],
  ['published', '組み終えました'],
  ['not_configured', 'Claude のトークンが設定されていません'],
  ['failed', '組めませんでした'],
] as const)('最も新しい紙面が %s なら、その状態と日付を表示すること', async (status, state) => {
  stubStatus({ latest_edition: { issued_on: '2026-01-02', status } })

  render(<StatusPanel />)

  expect(await screen.findByText(state)).toBeInTheDocument()
  expect(screen.getByText(`${formatDay('2026-01-02')}の紙面`)).toBeInTheDocument()
})

test('紙面をまだ組んでいないことを表示すること', async () => {
  stubStatus({})

  render(<StatusPanel />)

  expect(await screen.findByText('まだ組んでいません')).toBeInTheDocument()
})

test('503 のときは DB に接続できないことを表示すること', async () => {
  stubStatus({ database: 'unavailable', llm_usage: null }, 503)

  render(<StatusPanel />)

  expect(await screen.findByText('接続できません')).toBeInTheDocument()
  expect(screen.getAllByText('確認できません')).toHaveLength(2)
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
