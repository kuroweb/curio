import { screen, within } from '@testing-library/react'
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
  ['no_candidates', '候補の記事がありません'],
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

test('LLM を呼び出した回数と費用の目安を、日ごとに、用途の内訳とともに表示すること', async () => {
  stubStatus({
    llm_usage: [
      {
        date: '2026-01-02',
        call_count: 13,
        cost_usd: 0.1404,
        purposes: [
          { purpose: 'edition', call_count: 1, cost_usd: 0.08 },
          { purpose: 'article_digest', call_count: 12, cost_usd: 0.0604 },
        ],
      },
      { date: '2026-01-01', call_count: 0, cost_usd: 0, purposes: [] },
    ],
  })

  render(<StatusPanel />)

  const table = await screen.findByRole('table', { name: 'LLM の利用量' })
  const [, today, yesterday] = within(table).getAllByRole('row')
  expect(within(today).getByText(`今日 ${formatDay('2026-01-02')}`)).toBeInTheDocument()
  expect(within(today).getByRole('cell', { name: '13回' })).toBeInTheDocument()
  expect(within(today).getByRole('cell', { name: '0.140ドル' })).toBeInTheDocument()
  expect(within(today).getByText('紙面 1回 0.080ドル')).toBeInTheDocument()
  expect(within(today).getByText('要点 12回 0.060ドル')).toBeInTheDocument()
  expect(within(yesterday).getByRole('cell', { name: formatDay('2026-01-01') })).toBeInTheDocument()
  expect(within(yesterday).getByRole('cell', { name: '0回' })).toBeInTheDocument()
})

test('LLM の費用が、請求される額ではないことを表示すること', async () => {
  stubStatus({})

  render(<StatusPanel />)

  expect(await screen.findByText(/請求される額ではありません/)).toBeInTheDocument()
})

test('503 のときは DB に接続できないことを表示すること', async () => {
  stubStatus({ database: 'unavailable', llm_usage: null }, 503)

  render(<StatusPanel />)

  expect(await screen.findByText('接続できません')).toBeInTheDocument()
  expect(screen.getAllByText('確認できません')).toHaveLength(2)
  expect(screen.queryByRole('table', { name: 'LLM の利用量' })).not.toBeInTheDocument()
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
