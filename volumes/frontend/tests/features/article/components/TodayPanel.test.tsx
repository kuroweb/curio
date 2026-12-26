import { render, screen, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'

import { TodayPanel } from '@/features/article/components/TodayPanel'
import { formatDate } from '@/lib/format'

import { apiError, article } from '../articles'

interface Stub {
  articles?: ReturnType<typeof article>[]
  sources?: object[]
  react?: () => Response
}

function stubApi({ articles = [], sources = [], react = () => Response.json({}) }: Stub) {
  const fetchMock = vi.fn<typeof fetch>(async (path, init) => {
    if (init?.method === 'POST') return react()
    if (path === '/api/v1/source/sources') return Response.json({ sources })
    return Response.json({ date: '2026-01-02', articles })
  })
  vi.stubGlobal('fetch', fetchMock)
  return fetchMock
}

function reactions(fetchMock: ReturnType<typeof stubApi>) {
  return fetchMock.mock.calls
    .filter(([, init]) => init?.method === 'POST')
    .map(([path, init]) => [path, JSON.parse(init?.body as string)])
}

describe('TodayPanel', () => {
  it('日付と残りの件数、題名、情報源、公開日を表示すること', async () => {
    stubApi({ articles: [article(1), article(2, { read: true })] })

    render(<TodayPanel />)

    expect(await screen.findByText('残り 1件')).toBeInTheDocument()
    expect(screen.getByText('1月2日(金)')).toBeInTheDocument()
    expect(screen.getByRole('progressbar')).toHaveAttribute('value', '1')
    const item = within(screen.getAllByRole('listitem')[0])
    expect(item.getByRole('link', { name: /記事1/ })).toHaveAttribute('target', '_blank')
    expect(item.getByText('Ruby')).toBeInTheDocument()
    expect(item.getByText(formatDate('2026-01-02T00:00:00.000Z'))).toHaveAttribute(
      'datetime',
      '2026-01-02T00:00:00.000Z',
    )
  })

  it('冒頭の文章と画像を表示し、ない記事では場所を空けないこと', async () => {
    const thumbnailUrl = '/api/v1/article/articles/1/thumbnail'
    stubApi({
      articles: [article(1, { excerpt: '冒頭の文章', thumbnail_url: thumbnailUrl }), article(2)],
    })

    render(<TodayPanel />)

    expect(await screen.findByText('冒頭の文章')).toBeInTheDocument()
    const [withImage, withoutImage] = screen.getAllByRole('listitem')
    expect(within(withImage).getByRole('presentation')).toHaveAttribute('src', thumbnailUrl)
    expect(within(withoutImage).queryByRole('presentation')).not.toBeInTheDocument()
  })

  it('元のページを開くと既読にし、最後の1件なら読み終わりを表示すること', async () => {
    const fetchMock = stubApi({ articles: [article(1)] })
    render(<TodayPanel />)

    await userEvent.click(await screen.findByRole('link', { name: /記事1/ }))

    expect(screen.getByText('今日の分を読み終わりました')).toBeInTheDocument()
    expect(screen.getByRole('button', { name: '未読に戻す: 記事1' })).toBeInTheDocument()
    expect(reactions(fetchMock)).toEqual([
      ['/api/v1/feedback/reactions', { article_id: 1, kind: 'opened' }],
    ])
  })

  it('開かずに既読にし、未読に戻せること', async () => {
    const fetchMock = stubApi({ articles: [article(1)] })
    render(<TodayPanel />)

    await userEvent.click(await screen.findByRole('button', { name: '既読にする: 記事1' }))
    await userEvent.click(await screen.findByRole('button', { name: '未読に戻す: 記事1' }))

    expect(await screen.findByText('残り 1件')).toBeInTheDocument()
    expect(reactions(fetchMock).map(([, body]) => body.kind)).toEqual(['read', 'unread'])
  })

  it('既読を保存できなければ、未読に戻して理由を表示すること', async () => {
    stubApi({ articles: [article(1)], react: () => apiError('見つかりません', 404) })
    render(<TodayPanel />)

    await userEvent.click(await screen.findByRole('button', { name: '既読にする: 記事1' }))

    expect(await screen.findByRole('alert')).toHaveTextContent('見つかりません')
    expect(screen.getByText('残り 1件')).toBeInTheDocument()
    expect(screen.getByRole('button', { name: '既読にする: 記事1' })).toBeInTheDocument()
  })

  it.each(['javascript:alert(1)', 'data:text/html,a', null])(
    'URL が %j なら、リンクにしないこと',
    async (url) => {
      stubApi({ articles: [article(1, { url })] })

      render(<TodayPanel />)

      expect(await screen.findByText('記事1')).toBeInTheDocument()
      expect(screen.queryByRole('link', { name: /記事1/ })).not.toBeInTheDocument()
    },
  )

  it('公開日を並びに使えない記事は、取得した日として表示すること', async () => {
    stubApi({ articles: [article(1, { published_at: null })] })

    render(<TodayPanel />)

    expect(
      await screen.findByText(`${formatDate('2026-01-02T00:00:00.000Z')}に取得`),
    ).toBeInTheDocument()
  })

  it('情報源が1件もなければ、登録へ案内すること', async () => {
    stubApi({})

    render(<TodayPanel />)

    expect(await screen.findByRole('link', { name: '情報源を登録する' })).toHaveAttribute(
      'href',
      '/source/new',
    )
  })

  it('情報源はあって対象の記事がなければ、すべての記事へ案内すること', async () => {
    stubApi({ sources: [{ id: 1, name: 'Ruby' }] })

    render(<TodayPanel />)

    expect(await screen.findByText('今日読む記事はまだありません')).toBeInTheDocument()
    expect(screen.getByRole('link', { name: '情報源の取得の状況を見る' })).toHaveAttribute(
      'href',
      '/source',
    )
    expect(screen.getByRole('link', { name: 'すべての記事を見る' })).toHaveAttribute(
      'href',
      '/article',
    )
    expect(screen.queryByRole('link', { name: '情報源を登録する' })).not.toBeInTheDocument()
    expect(screen.queryByText('今日の分を読み終わりました')).not.toBeInTheDocument()
    expect(screen.queryByRole('alert')).not.toBeInTheDocument()
  })

  it('読み込めなければそのことを表示し、もう一度読み込めること', async () => {
    const fetchMock = stubApi({ articles: [article(1)] })
    fetchMock.mockResolvedValueOnce(apiError('失敗'))
    render(<TodayPanel />)

    expect(await screen.findByRole('alert')).toHaveTextContent('今日の記事を読み込めません')
    await userEvent.click(screen.getByRole('button', { name: 'もう一度読み込む' }))

    expect(await screen.findByText('残り 1件')).toBeInTheDocument()
    expect(screen.queryByRole('alert')).not.toBeInTheDocument()
  })
})
