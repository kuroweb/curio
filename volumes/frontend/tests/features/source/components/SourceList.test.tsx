import { screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'

import { SourceList } from '@/features/source/components/SourceList'
import { formatDateTime } from '@/lib/format'
import { render } from '@/tests/render'
import type { components } from '@/types/api-schema'

type Source = components['schemas']['Source.Source']

const SOURCE: Source = {
  id: 1,
  name: 'Ruby',
  fetch_method: 'rss',
  url: 'https://example.com/feed',
  link_selector: null,
  search_query: null,
  search_attribute: 'title',
  min_points: null,
  fetch_interval_minutes: null,
  enabled: true,
  read_article_pages: true,
  trending: false,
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

async function openMenu(name = 'Ruby') {
  await userEvent.click(await screen.findByRole('button', { name: `${name}の操作` }))
}

describe('SourceList', () => {
  it('取得の状況を表示すること', async () => {
    stubApi([SOURCE])

    render(<SourceList />)

    const item = within(await screen.findByRole('region', { name: 'Ruby' }))
    expect(item.getByText('取得間隔: 自動')).toBeInTheDocument()
    expect(item.getByText('20件（新着 3件）')).toBeInTheDocument()
    expect(item.getByText(formatDateTime(SOURCE.last_succeeded_at!))).toBeInTheDocument()
    expect(item.getByText(formatDateTime(SOURCE.next_fetch_at))).toBeInTheDocument()
  })

  it('Hacker News の情報源では、検索語とポイントの下限を表示すること', async () => {
    const source = { ...SOURCE, fetch_method: 'hacker_news', min_points: 50 } as const
    stubApi([
      { ...source, search_query: 'ruby' },
      { ...source, id: 2, name: 'HN', search_query: null },
    ])

    render(<SourceList />)

    expect(await screen.findByText(/検索語: ruby、50ポイント以上/)).toBeInTheDocument()
    expect(screen.getByText(/すべての投稿、50ポイント以上/)).toBeInTheDocument()
  })

  it('失敗の理由と、取りこぼしの疑いを表示すること', async () => {
    stubApi([{ ...SOURCE, last_error: 'HTTP 404', failure_count: 2, all_items_new: true }])

    render(<SourceList />)

    expect(await screen.findByText(/HTTP 404.*相手サイトの失敗が連続2回/)).toBeInTheDocument()
    expect(screen.getByText(/取りこぼした記事/)).toBeInTheDocument()
  })

  it('失敗している情報源だけを上に示し、その情報源へ移れること', async () => {
    stubApi([
      SOURCE,
      { ...SOURCE, id: 2, name: '失敗中', last_error: 'HTTP 404' },
      { ...SOURCE, id: 3, name: '休止中の失敗', enabled: false, last_error: 'HTTP 404' },
    ])

    render(<SourceList />)

    const link = await screen.findByRole('link', { name: '失敗中' })
    expect(link).toHaveAttribute('href', '#source-2')
    expect(screen.getByRole('heading', { name: '失敗中' })).toHaveAttribute('id', 'source-2')
    expect(screen.queryByRole('link', { name: 'Ruby' })).not.toBeInTheDocument()
    expect(screen.queryByRole('link', { name: '休止中の失敗' })).not.toBeInTheDocument()
  })

  it.each([
    ['正常', {}],
    ['失敗', { last_error: 'HTTP 404', all_items_new: true }],
    ['要確認', { all_items_new: true }],
    ['取得中', { fetching: true, last_error: 'HTTP 404' }],
    ['未取得', { last_succeeded_at: null }],
    ['休止中', { enabled: false, last_error: 'HTTP 404' }],
  ])('状態を「%s」と表示すること', async (label, attributes) => {
    stubApi([{ ...SOURCE, ...attributes }])

    render(<SourceList />)

    expect(await screen.findByText(label)).toBeInTheDocument()
  })

  it('プロキシの失敗だけのときは、連続の回数を付けずに理由を表示すること', async () => {
    stubApi([{ ...SOURCE, last_error: 'プロキシに接続できませんでした' }])

    render(<SourceList />)

    expect(await screen.findByText('プロキシに接続できませんでした')).toBeInTheDocument()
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

  it('送っている間は、メニューのボタンにフォーカスを残し、メニューを開かないこと', async () => {
    let finish = (_response: Response) => {}
    vi.stubGlobal(
      'fetch',
      vi.fn<typeof fetch>((_path, init) =>
        init?.method
          ? new Promise((resolve) => (finish = resolve))
          : Promise.resolve(Response.json({ sources: [SOURCE] })),
      ),
    )
    render(<SourceList />)
    const button = await screen.findByRole('button', { name: 'Rubyの操作' })
    button.focus()
    await userEvent.keyboard('{Enter}')
    ;(await screen.findByRole('menuitem', { name: '今すぐ取得' })).focus()
    await userEvent.keyboard('{Enter}')

    await waitFor(() => expect(button).toHaveAttribute('aria-disabled', 'true'))
    await waitFor(() => expect(button).toHaveFocus())
    await waitFor(() => expect(screen.queryByRole('menu')).not.toBeInTheDocument())
    await userEvent.keyboard('{Enter}')
    finish(Response.json({ ...SOURCE, fetching: true }))

    expect(await screen.findByText('取得中')).toBeInTheDocument()
    expect(button).not.toHaveAttribute('aria-disabled')
    expect(button).toHaveFocus()
    expect(screen.queryByRole('menu')).not.toBeInTheDocument()
  })

  it('今すぐ取得を押すと、取得中と表示し、もう一度押せないこと', async () => {
    const fetchMock = stubApi([SOURCE], () => Response.json({ ...SOURCE, fetching: true }))
    render(<SourceList />)

    await openMenu()
    await userEvent.click(await screen.findByRole('menuitem', { name: '今すぐ取得' }))

    expect(await screen.findByText('取得中')).toBeInTheDocument()
    await openMenu()
    expect(await screen.findByRole('menuitem', { name: '今すぐ取得' })).toBeDisabled()
    expect(fetchMock).toHaveBeenCalledWith(
      '/api/v1/source/sources/1/fetch',
      expect.objectContaining({ method: 'POST' }),
    )
  })

  it('休止すると、休止中と表示し、今すぐ取得を押せないこと', async () => {
    const fetchMock = stubApi([SOURCE], () => Response.json({ ...SOURCE, enabled: false }))
    render(<SourceList />)

    await openMenu()
    await userEvent.click(await screen.findByRole('menuitem', { name: '休止する' }))

    expect(await screen.findByText('休止中')).toBeInTheDocument()
    await openMenu()
    expect(await screen.findByRole('menuitem', { name: '今すぐ取得' })).toBeDisabled()
    expect(screen.getByRole('menuitem', { name: '再開する' })).toBeEnabled()
    expect(fetchMock).toHaveBeenCalledWith(
      '/api/v1/source/sources/1',
      expect.objectContaining({ method: 'PATCH', body: '{"enabled":false}' }),
    )
  })

  it('操作に失敗したら、理由を表示すること', async () => {
    const error = { code: 400, message: '休止中の情報源は取得できません', details: [] }
    stubApi([SOURCE], () => Response.json({ error }, { status: 400 }))
    render(<SourceList />)

    await openMenu()
    await userEvent.click(await screen.findByRole('menuitem', { name: '今すぐ取得' }))

    expect(await screen.findByRole('alert')).toHaveTextContent(
      '取得を始められませんでした: 休止中の情報源は取得できません',
    )
    await openMenu()
    expect(await screen.findByRole('menuitem', { name: '今すぐ取得' })).toBeEnabled()
  })

  describe('削除', () => {
    function stubDeletion(deleteResponse: () => Response, savedCount = 0) {
      const fetchMock = vi.fn<typeof fetch>(async (path, init) => {
        if (init?.method === 'DELETE') return deleteResponse()
        if (String(path).endsWith('/deletion_preview')) {
          return Response.json({
            deleted_article_count: 12,
            deleted_saved_article_count: savedCount,
            kept_article_count: 3,
          })
        }
        return Response.json({ sources: [SOURCE] })
      })
      vi.stubGlobal('fetch', fetchMock)
      return () => fetchMock.mock.calls.filter(([, init]) => init?.method === 'DELETE')
    }

    it('消える記事と残る記事の件数を示し、確かめてから消すこと', async () => {
      const deletions = stubDeletion(() => new Response(null, { status: 204 }))
      render(<SourceList />)

      await openMenu()
      await userEvent.click(await screen.findByRole('menuitem', { name: '削除' }))
      const dialog = within(await screen.findByRole('dialog', { name: '「Ruby」を削除しますか？' }))
      expect(await dialog.findByText('12件')).toBeInTheDocument()
      expect(dialog.getByText(/3件は残ります/)).toBeInTheDocument()
      expect(deletions()).toHaveLength(0)
      await userEvent.click(dialog.getByRole('button', { name: '削除する' }))

      const result = await screen.findByRole('status')
      expect(result).toHaveTextContent('「Ruby」を削除しました')
      expect(result).toHaveFocus()
      expect(screen.queryByRole('region', { name: 'Ruby' })).not.toBeInTheDocument()
      expect(deletions().map(([path]) => path)).toEqual(['/api/v1/source/sources/1'])
    })

    it('キャンセルしたら、消さずに閉じること', async () => {
      const deletions = stubDeletion(() => new Response(null, { status: 204 }))
      render(<SourceList />)

      await openMenu()
      await userEvent.click(await screen.findByRole('menuitem', { name: '削除' }))
      await userEvent.click(screen.getByRole('button', { name: 'キャンセル' }))

      await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())
      expect(deletions()).toHaveLength(0)
    })

    it.each([
      [2, 1],
      [0, 0],
    ])(
      '取っておいた記事が%i件消えるとき、その件数の文を%i個出すこと',
      async (savedCount, shown) => {
        stubDeletion(() => new Response(null, { status: 204 }), savedCount)
        render(<SourceList />)

        await openMenu()
        await userEvent.click(await screen.findByRole('menuitem', { name: '削除' }))
        await screen.findByText('12件')

        expect(screen.queryAllByText(/「あとで読む」に入れた記事/)).toHaveLength(shown)
      },
    )

    it('削除に失敗したら、理由を表示して情報源を残すこと', async () => {
      const error = { code: 503, message: '失敗', details: [] }
      stubDeletion(() => Response.json({ error }, { status: 503 }))
      render(<SourceList />)

      await openMenu()
      await userEvent.click(await screen.findByRole('menuitem', { name: '削除' }))
      await screen.findByText('12件')
      await userEvent.click(screen.getByRole('button', { name: '削除する' }))

      expect(await screen.findByRole('alert')).toHaveTextContent('削除できませんでした: 失敗')
      expect(screen.getByRole('region', { name: 'Ruby' })).toBeInTheDocument()
    })
  })
})
