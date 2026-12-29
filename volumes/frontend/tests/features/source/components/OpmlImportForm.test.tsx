import { screen, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'

import { OpmlImportForm } from '@/features/source/components/OpmlImportForm'
import { render } from '@/tests/render'

const OPML = '<opml><body><outline text="記事" xmlUrl="https://example.com/a"/></body></opml>'

function stubFetch(...responses: Response[]) {
  const fetchMock = vi.fn<typeof fetch>(async () => responses.shift() ?? Response.error())
  vi.stubGlobal('fetch', fetchMock)
  return fetchMock
}

async function submit(...contents: BlobPart[]) {
  const input = document.querySelector<HTMLInputElement>('input[type="file"]')!
  await userEvent.upload(input, new File(contents, 'feeds.opml'))
  await userEvent.click(screen.getByRole('button', { name: '取り込む' }))
}

describe('OpmlImportForm', () => {
  it('ファイルの中身を送り、登録した件数と、飛ばしたフィードの理由を表示すること', async () => {
    const skipped = [
      { name: 'A', url: 'https://example.com/a', reason: 'すでに登録されています' },
      { name: '', url: '', reason: '名前を入力してください' },
    ]
    const fetchMock = stubFetch(Response.json({ imported_count: 3, skipped }))
    render(<OpmlImportForm />)

    await submit(OPML)

    const result = await screen.findByRole('status')
    expect(result).toHaveTextContent('3件を登録し、2件を飛ばしました')
    expect(result).toHaveFocus()
    const feeds = within(screen.getByRole('region', { name: '飛ばしたフィード' }))
    expect(feeds.getAllByRole('listitem').map((item) => item.textContent)).toEqual([
      'Ahttps://example.com/aすでに登録されています',
      '（名前なし）（URL なし）名前を入力してください',
    ])
    const [path, init] = fetchMock.mock.calls[0]
    expect(path).toBe('/api/v1/source/opml_imports')
    expect(JSON.parse(init?.body as string)).toEqual({ opml: OPML })
    expect(screen.queryByText('feeds.opml')).not.toBeInTheDocument()
  })

  it('すべて登録できたら、飛ばしたフィードの一覧を出さないこと', async () => {
    stubFetch(Response.json({ imported_count: 1, skipped: [] }))
    render(<OpmlImportForm />)

    await submit(OPML)

    expect(await screen.findByRole('status')).toHaveTextContent('1件を登録し、0件を飛ばしました')
    expect(screen.queryByRole('region', { name: '飛ばしたフィード' })).not.toBeInTheDocument()
  })

  it('ファイルを選ばなければ、送信しないこと', async () => {
    const fetchMock = stubFetch()
    render(<OpmlImportForm />)

    await userEvent.click(screen.getByRole('button', { name: '取り込む' }))

    expect(screen.getByText('OPML ファイルを選んでください')).toBeInTheDocument()
    expect(screen.getByLabelText(/^OPML ファイル/)).toHaveFocus()
    expect(fetchMock).not.toHaveBeenCalled()
  })

  it('大きすぎるファイルは、送信しないこと', async () => {
    const fetchMock = stubFetch()
    render(<OpmlImportForm />)

    await submit('a'.repeat(500 * 1024 + 1))

    expect(screen.getByText('500KB以内のファイルを選んでください')).toBeInTheDocument()
    expect(fetchMock).not.toHaveBeenCalled()
  })

  it('UTF-8 でないファイルは、送信せずに理由を表示すること', async () => {
    const fetchMock = stubFetch()
    render(<OpmlImportForm />)

    await submit(new Uint8Array([0x8b, 0x4c, 0x8e, 0x96]))

    expect(await screen.findByRole('alert')).toHaveTextContent('文字コードが UTF-8 ではありません')
    expect(fetchMock).not.toHaveBeenCalled()
  })

  it('取り込めなければ、理由を表示し、選んだファイルを残すこと', async () => {
    const error = { code: 400, message: 'OPML ファイルの書式が壊れています', details: [] }
    stubFetch(Response.json({ error }, { status: 400 }))
    render(<OpmlImportForm />)

    await submit(OPML)

    expect(await screen.findByRole('alert')).toHaveTextContent(
      '取り込めませんでした: OPML ファイルの書式が壊れています',
    )
    expect(screen.getByText('feeds.opml')).toBeInTheDocument()
  })
})
