import { fireEvent, screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { expect, test, vi } from 'vitest'

import { EditionRecomposePanel } from '@/features/article/components/EditionRecomposePanel'
import { formatDay } from '@/lib/format'
import { article, edition } from '@/tests/features/article/articles'
import { render } from '@/tests/render'
import type { components } from '@/types/api-schema'

type Recomposition = components['schemas']['Article.EditionRecomposition']

const RECOMPOSITIONS_PATH = '/api/v1/article/edition_recompositions'
const EDITION_PATH = '/api/v1/article/editions/2026-01-02'
const NOT_FOUND = { error: { code: 404, message: '見つかりません', details: [] } }

function recomposition(id: number, attributes: Partial<Recomposition> = {}): Recomposition {
  return {
    id,
    issued_on: '2026-01-02',
    status: 'succeeded',
    error: null,
    created_at: '2026-01-05T00:00:00.000Z',
    ...attributes,
  }
}

function stubApi(responses: Record<string, () => Response> = {}, remainingCount = 5) {
  const recompositions: Recomposition[] = []
  const fetchMock = vi.fn<typeof fetch>(async (path, init) => {
    const respond = responses[`${init?.method ?? 'GET'} ${String(path)}`]
    if (respond) return respond()
    if (path !== RECOMPOSITIONS_PATH) return Response.json(NOT_FOUND, { status: 404 })
    if (init?.method !== 'POST') {
      return Response.json({ recompositions, remaining_count: remainingCount })
    }
    recompositions.unshift(recomposition(1, { status: 'queued' }))
    return Response.json(recompositions[0], { status: 202 })
  })
  vi.stubGlobal('fetch', fetchMock)
  return fetchMock
}

function enterDate() {
  fireEvent.change(screen.getByLabelText('日付'), { target: { value: '2026-01-02' } })
}

function posts(fetchMock: ReturnType<typeof stubApi>) {
  return fetchMock.mock.calls.filter(([, init]) => init?.method === 'POST')
}

test('日付を指定しなければ、何も始めず、指定するよう伝えること', async () => {
  const fetchMock = stubApi()
  render(<EditionRecomposePanel />)

  await userEvent.click(screen.getByRole('button', { name: '組み直す' }))

  expect(screen.getByText('日付を指定してください')).toBeInTheDocument()
  expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
  expect(posts(fetchMock)).toHaveLength(0)
})

test('候補の記事と、外した件数を表示し、日付を変えると消すこと', async () => {
  const fetchMock = stubApi({
    [`GET ${EDITION_PATH}/candidates`]: () =>
      Response.json({ articles: [article(1), article(2)], omitted_count: 3 }),
  })
  render(<EditionRecomposePanel />)
  enterDate()

  await userEvent.click(screen.getByRole('button', { name: '候補の記事を見る' }))

  const list = await screen.findByRole('list', { name: `${formatDay('2026-01-02')}の候補の記事` })
  expect(within(list).getByRole('link', { name: /記事1/ })).toBeInTheDocument()
  expect(screen.getByText('2件（ほかに、多すぎて外した記事が3件）')).toBeInTheDocument()
  expect(posts(fetchMock)).toHaveLength(0)

  fireEvent.change(screen.getByLabelText('日付'), { target: { value: '2026-01-01' } })
  expect(screen.queryByText(/の候補の記事/)).not.toBeInTheDocument()
})

test('候補を読み込めなければ、理由を表示すること', async () => {
  const error = { code: 400, message: '今日より後の日付は指定できません', details: [] }
  stubApi({ [`GET ${EDITION_PATH}/candidates`]: () => Response.json({ error }, { status: 400 }) })
  render(<EditionRecomposePanel />)
  enterDate()

  await userEvent.click(screen.getByRole('button', { name: '候補の記事を見る' }))

  expect(await screen.findByRole('alert')).toHaveTextContent('今日より後の日付は指定できません')
})

test('紙面がある日付では、置き換わることを確かめてから始め、状況を表示すること', async () => {
  const fetchMock = stubApi({ [`GET ${EDITION_PATH}`]: () => Response.json(edition([])) })
  render(<EditionRecomposePanel />)
  enterDate()

  await userEvent.click(screen.getByRole('button', { name: '組み直す' }))
  const dialog = await screen.findByRole('dialog')
  expect(await within(dialog).findByText(/元には戻せません/)).toBeInTheDocument()
  expect(posts(fetchMock)).toHaveLength(0)
  await userEvent.click(within(dialog).getByRole('button', { name: '置き換える' }))

  expect(await screen.findByText('順番待ち')).toBeInTheDocument()
  await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())
  expect(posts(fetchMock)).toHaveLength(1)
  expect(posts(fetchMock)[0]?.[1]?.body).toBe('{"issued_on":"2026-01-02"}')
})

test('紙面がない日付では、新しく作ることを伝え、キャンセルすれば始めないこと', async () => {
  const fetchMock = stubApi()
  render(<EditionRecomposePanel />)
  enterDate()

  await userEvent.click(screen.getByRole('button', { name: '組み直す' }))
  const dialog = await screen.findByRole('dialog')
  expect(await within(dialog).findByText(/新しく作ります/)).toBeInTheDocument()
  expect(within(dialog).getByRole('button', { name: '作る' })).toBeEnabled()
  await userEvent.click(within(dialog).getByRole('button', { name: 'キャンセル' }))

  await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())
  expect(posts(fetchMock)).toHaveLength(0)
})

test('始められなければ、確認を開いたまま理由を表示すること', async () => {
  const error = { code: 400, message: 'この日付の紙面は、いま組んでいます', details: [] }
  stubApi({ [`POST ${RECOMPOSITIONS_PATH}`]: () => Response.json({ error }, { status: 400 }) })
  render(<EditionRecomposePanel />)
  enterDate()

  await userEvent.click(screen.getByRole('button', { name: '組み直す' }))
  await userEvent.click(await screen.findByRole('button', { name: '作る' }))

  expect(await screen.findByRole('alert')).toHaveTextContent('この日付の紙面は、いま組んでいます')
  expect(screen.getByRole('dialog')).toBeInTheDocument()
})

test('実行中、成功、失敗とその理由を表示し、成功した紙面だけを開けるようにすること', async () => {
  const recompositions = [
    recomposition(3, { issued_on: '2026-01-03', status: 'running' }),
    recomposition(2, { status: 'failed', error: '候補の記事がありません' }),
    recomposition(1, { issued_on: '2026-01-01' }),
  ]
  stubApi({
    [`GET ${RECOMPOSITIONS_PATH}`]: () => Response.json({ recompositions, remaining_count: 2 }),
  })
  render(<EditionRecomposePanel />)

  expect(await screen.findByText('実行中')).toBeInTheDocument()
  expect(screen.getByText('失敗')).toBeInTheDocument()
  expect(screen.getByText('候補の記事がありません')).toBeInTheDocument()
  expect(screen.getByText('今日はあと2回')).toBeInTheDocument()
  expect(screen.getAllByRole('link').map((link) => link.getAttribute('href'))).toEqual([
    '/article/edition/2026-01-01',
  ])
})

test('組み直しの履歴は新しい3件だけを表示し、押すと残りも表示すること', async () => {
  const recompositions = [5, 4, 3, 2, 1].map((day) =>
    recomposition(day, { issued_on: `2026-01-0${day}` }),
  )
  stubApi({
    [`GET ${RECOMPOSITIONS_PATH}`]: () => Response.json({ recompositions, remaining_count: 2 }),
  })
  render(<EditionRecomposePanel />)
  const list = await screen.findByRole('list', { name: '組み直しの履歴' })
  expect(within(list).getAllByRole('listitem')).toHaveLength(3)

  await userEvent.click(screen.getByRole('button', { name: '組み直しの履歴をあと2件見る' }))

  const items = within(list).getAllByRole('listitem')
  expect(items).toHaveLength(5)
  expect(items[3]).toHaveFocus()
  expect(screen.queryByRole('button', { name: /組み直しの履歴/ })).not.toBeInTheDocument()
})

test('回数を使い切ったら、組み直せないようにすること', async () => {
  stubApi({}, 0)
  render(<EditionRecomposePanel />)

  expect(await screen.findByText('今日はあと0回')).toBeInTheDocument()
  expect(screen.getByRole('button', { name: '組み直す' })).toBeDisabled()
})
