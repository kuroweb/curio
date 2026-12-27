import { screen, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'

import { EditionArchive } from '@/features/article/components/EditionArchive'
import { formatDay } from '@/lib/format'
import { render } from '@/tests/render'

import { apiError, article } from '../articles'

function summary(issuedOn: string, headlines: string[]) {
  return {
    issued_on: issuedOn,
    topics: headlines.map((headline, id) => ({ id, section: 'main', headline })),
    lead_article: headlines.length === 0 ? null : article(1),
  }
}

function stubApi(...pages: (object | Response)[]) {
  const urls: string[] = []
  vi.stubGlobal(
    'fetch',
    vi.fn<typeof fetch>(async (input) => {
      urls.push(String(input))
      const page = pages.shift() ?? { editions: [], next_cursor: null }
      return page instanceof Response ? page : Response.json(page)
    }),
  )
  return urls
}

describe('EditionArchive', () => {
  it('月ごとに分け、その日の話題の見出しを並べ、紙面へ移れること', async () => {
    stubApi({
      editions: [summary('2026-01-02', ['見出し1', '見出し2']), summary('2025-12-31', [])],
      next_cursor: null,
    })

    render(<EditionArchive />)

    const january = within(await screen.findByRole('region', { name: '2026年1月' }))
    expect(
      january.getByRole('link', { name: `${formatDay('2026-01-02')} 見出し1` }),
    ).toHaveAttribute('href', '/article/edition/2026-01-02')
    expect(january.getByText('見出し2')).toBeInTheDocument()
    expect(
      within(screen.getByRole('region', { name: '2025年12月' })).getByRole('link', {
        name: /話題はありません/,
      }),
    ).toHaveAttribute('href', '/article/edition/2025-12-31')
  })

  it('先頭の話題の記事に画像がなければ、情報源の名前の枠を出すこと', async () => {
    stubApi({ editions: [summary('2026-01-02', ['見出し1'])], next_cursor: null })

    render(<EditionArchive />)

    expect(
      await screen.findByText('Ruby', { selector: '[aria-hidden=true] *' }),
    ).toBeInTheDocument()
  })

  it('続きを読み込み、足した紙面の先頭へ移ること', async () => {
    const urls = stubApi(
      { editions: [summary('2026-01-02', ['新しい'])], next_cursor: '2026-01-02' },
      { editions: [summary('2026-01-01', ['古い'])], next_cursor: null },
    )
    render(<EditionArchive />)

    await userEvent.click(await screen.findByRole('button', { name: '続きを読み込む' }))

    expect(await screen.findByText('すべて表示しました')).toBeInTheDocument()
    expect(screen.getAllByRole('listitem')[1]).toHaveFocus()
    expect(urls.at(-1)).toBe('/api/v1/article/editions?cursor=2026-01-02')
  })

  it('紙面がなければ、そのことを表示すること', async () => {
    stubApi({ editions: [], next_cursor: null })

    render(<EditionArchive />)

    expect(await screen.findByText('紙面はまだありません')).toBeInTheDocument()
  })

  it('読み込めなければ、そのことを表示すること', async () => {
    stubApi(apiError('失敗'))

    render(<EditionArchive />)

    expect(await screen.findByRole('alert')).toHaveTextContent('紙面一覧を読み込めません')
  })
})
