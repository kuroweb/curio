import { screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'

import { EditionArchive } from '@/features/article/components/EditionArchive'
import { formatDay } from '@/lib/format'
import { render } from '@/tests/render'

import { apiError } from '../articles'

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
  it('日付と先頭の見出しを並べ、その日の紙面へ移れること', async () => {
    stubApi({
      editions: [
        { issued_on: '2026-01-02', headline: '見出し' },
        { issued_on: '2026-01-01', headline: null },
      ],
      next_cursor: null,
    })

    render(<EditionArchive />)

    expect(await screen.findByRole('link', { name: /見出し/ })).toHaveAttribute(
      'href',
      '/article/edition/2026-01-02',
    )
    expect(screen.getByText(formatDay('2026-01-02'))).toBeInTheDocument()
    expect(screen.getByRole('link', { name: /話題はありません/ })).toBeInTheDocument()
  })

  it('続きを読み込み、足した紙面の先頭へ移ること', async () => {
    const urls = stubApi(
      { editions: [{ issued_on: '2026-01-02', headline: '新しい' }], next_cursor: '2026-01-02' },
      { editions: [{ issued_on: '2026-01-01', headline: '古い' }], next_cursor: null },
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

    expect(await screen.findByRole('alert')).toHaveTextContent('過去の紙面を読み込めません')
  })
})
