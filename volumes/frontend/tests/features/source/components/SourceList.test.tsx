import { render, screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { beforeAll, describe, expect, it, vi } from 'vitest'

import { SourceList } from '@/features/source/components/SourceList'
import { formatDateTime } from '@/lib/format'
import type { components } from '@/types/api-schema'

type Source = components['schemas']['Source.Source']

const SOURCE: Source = {
  id: 1,
  name: 'Ruby',
  fetch_method: 'rss',
  url: 'https://example.com/feed',
  search_query: null,
  min_points: null,
  fetch_interval_minutes: null,
  enabled: true,
  read_article_pages: true,
  fetching: false,
  next_fetch_at: '2026-01-02T00:00:00.000Z',
  last_succeeded_at: '2026-01-01T00:00:00.000Z',
  item_count: 20,
  new_item_count: 3,
  all_items_new: false,
  failure_count: 0,
  last_error: null,
}

function stubApi(sources: Source[], change?: () => Response) {
  const fetchMock = vi.fn<typeof fetch>(async (_path, init) =>
    init?.method && change ? change() : Response.json({ sources }),
  )
  vi.stubGlobal('fetch', fetchMock)
  return fetchMock
}

// jsdom は dialog の開閉を実装していない。
beforeAll(() => {
  HTMLDialogElement.prototype.showModal = function () {
    this.open = true
  }
  HTMLDialogElement.prototype.close = function () {
    this.open = false
    this.dispatchEvent(new Event('close'))
  }
})

describe('SourceList', () => {
  it('取得の状況を表示すること', async () => {
    stubApi([SOURCE])

    render(<SourceList />)

    const item = within(await screen.findByRole('region', { name: 'Ruby' }))
    expect(item.getByText('自動')).toBeInTheDocument()
    expect(item.getByText('20件（新着 3件）')).toBeInTheDocument()
    expect(item.getByText(formatDateTime(SOURCE.last_succeeded_at!))).toBeInTheDocument()
    expect(item.getByText(formatDateTime(SOURCE.next_fetch_at))).toBeInTheDocument()
  })

  it('失敗の理由と、取りこぼしの疑いを表示すること', async () => {
    stubApi([{ ...SOURCE, last_error: 'HTTP 404', failure_count: 2, all_items_new: true }])

    render(<SourceList />)

    expect(await screen.findByText(/相手サイトの失敗が連続2回.*HTTP 404/)).toBeInTheDocument()
    expect(screen.getByText(/取りこぼした記事/)).toBeInTheDocument()
  })

  it('プロキシの失敗だけのときは、連続の回数を付けずに理由を表示すること', async () => {
    stubApi([{ ...SOURCE, last_error: 'プロキシに接続できませんでした' }])

    render(<SourceList />)

    expect(
      await screen.findByText('取得に失敗しています: プロキシに接続できませんでした'),
    ).toBeInTheDocument()
  })

  it('0件のときは、読み込みの失敗と区別して表示すること', async () => {
    stubApi([])

    render(<SourceList />)

    expect(await screen.findByText('情報源はまだ登録されていません')).toBeInTheDocument()
    expect(screen.queryByRole('alert')).not.toBeInTheDocument()
  })

  it('読み込めなければ、そのことを表示すること', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn(async () => new Response('Bad Gateway', { status: 502 })),
    )

    render(<SourceList />)

    expect(await screen.findByRole('alert')).toHaveTextContent('情報源を読み込めません')
  })

  it('今すぐ取得を押すと、取得中と表示し、もう一度押せないこと', async () => {
    const fetchMock = stubApi([SOURCE], () => Response.json({ ...SOURCE, fetching: true }))
    render(<SourceList />)

    await userEvent.click(await screen.findByRole('button', { name: '今すぐ取得' }))

    expect(await screen.findByText('取得中')).toBeInTheDocument()
    expect(screen.getByRole('button', { name: '今すぐ取得' })).toBeDisabled()
    expect(fetchMock).toHaveBeenCalledWith(
      '/api/v1/source/sources/1/fetch',
      expect.objectContaining({ method: 'POST' }),
    )
  })

  it('休止すると、休止中と表示し、今すぐ取得を押せないこと', async () => {
    const fetchMock = stubApi([SOURCE], () => Response.json({ ...SOURCE, enabled: false }))
    render(<SourceList />)

    await userEvent.click(await screen.findByRole('button', { name: '休止する' }))

    expect(await screen.findByText('休止中')).toBeInTheDocument()
    expect(screen.getByRole('button', { name: '今すぐ取得' })).toBeDisabled()
    expect(screen.getByRole('button', { name: '再開する' })).toBeEnabled()
    expect(fetchMock).toHaveBeenCalledWith(
      '/api/v1/source/sources/1',
      expect.objectContaining({ method: 'PATCH', body: '{"enabled":false}' }),
    )
  })

  it('操作に失敗したら、理由を表示すること', async () => {
    const error = { code: 400, message: '休止中の情報源は取得できません', details: [] }
    stubApi([SOURCE], () => Response.json({ error }, { status: 400 }))
    render(<SourceList />)

    await userEvent.click(await screen.findByRole('button', { name: '今すぐ取得' }))

    expect(await screen.findByRole('alert')).toHaveTextContent('休止中の情報源は取得できません')
    await waitFor(() => expect(screen.getByRole('button', { name: '今すぐ取得' })).toBeEnabled())
  })

  describe('削除', () => {
    function stubDeletion(deleteResponse: () => Response) {
      const fetchMock = vi.fn<typeof fetch>(async (path, init) => {
        if (init?.method === 'DELETE') return deleteResponse()
        if (String(path).endsWith('/deletion_preview')) {
          return Response.json({ deleted_article_count: 12, kept_article_count: 3 })
        }
        return Response.json({ sources: [SOURCE] })
      })
      vi.stubGlobal('fetch', fetchMock)
      return () => fetchMock.mock.calls.filter(([, init]) => init?.method === 'DELETE')
    }

    it('消える記事と残る記事の件数を示し、確かめてから消すこと', async () => {
      const deletions = stubDeletion(() => new Response(null, { status: 204 }))
      render(<SourceList />)

      await userEvent.click(await screen.findByRole('button', { name: '削除' }))
      const dialog = within(screen.getByRole('dialog', { name: '「Ruby」を削除しますか？' }))
      expect(await dialog.findByText('12件')).toBeInTheDocument()
      expect(dialog.getByText(/3件は残ります/)).toBeInTheDocument()
      expect(deletions()).toHaveLength(0)
      await userEvent.click(dialog.getByRole('button', { name: '削除する' }))

      expect(await screen.findByText('「Ruby」を削除しました')).toHaveFocus()
      expect(screen.queryByRole('region', { name: 'Ruby' })).not.toBeInTheDocument()
      expect(deletions().map(([path]) => path)).toEqual(['/api/v1/source/sources/1'])
    })

    it('キャンセルしたら、消さずに閉じること', async () => {
      const deletions = stubDeletion(() => new Response(null, { status: 204 }))
      render(<SourceList />)

      await userEvent.click(await screen.findByRole('button', { name: '削除' }))
      await userEvent.click(screen.getByRole('button', { name: 'キャンセル' }))

      expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
      expect(deletions()).toHaveLength(0)
    })

    it('削除に失敗したら、理由を表示して情報源を残すこと', async () => {
      const error = { code: 503, message: '失敗', details: [] }
      stubDeletion(() => Response.json({ error }, { status: 503 }))
      render(<SourceList />)

      await userEvent.click(await screen.findByRole('button', { name: '削除' }))
      await screen.findByText('12件')
      await userEvent.click(screen.getByRole('button', { name: '削除する' }))

      expect(await screen.findByRole('alert')).toHaveTextContent('削除できませんでした: 失敗')
      expect(screen.getByRole('region', { name: 'Ruby' })).toBeInTheDocument()
    })
  })
})
