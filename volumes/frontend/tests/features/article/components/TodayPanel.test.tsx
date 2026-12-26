import { fireEvent, render, screen, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'

import { TodayPanel } from '@/features/article/components/TodayPanel'
import { formatDate } from '@/lib/format'

import { apiError, article, edition, topic } from '../articles'

const THUMBNAIL_URL = '/api/v1/article/articles/1/thumbnail'
const TILE = { selector: '[aria-hidden=true] *' }

interface Stub {
  articles?: ReturnType<typeof article>[]
  edition?: ReturnType<typeof edition> | null
  status?: string
  sources?: object[]
  react?: () => Response
}

function stubApi({
  articles = [],
  edition = null,
  status = edition ? 'published' : 'waiting',
  sources = [],
  react = () => Response.json({}),
}: Stub) {
  const fetchMock = vi.fn<typeof fetch>(async (path, init) => {
    if (init?.method === 'POST') return react()
    if (path === '/api/v1/source/sources') return Response.json({ sources })
    return Response.json({ date: '2026-01-02', articles, edition, edition_status: status })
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
    expect(item.getByText('Ruby', { ignore: TILE.selector })).toBeInTheDocument()
    expect(item.getByText(formatDate('2026-01-02T00:00:00.000Z'))).toHaveAttribute(
      'datetime',
      '2026-01-02T00:00:00.000Z',
    )
  })

  it('冒頭の文章と画像を表示すること', async () => {
    stubApi({ articles: [article(1, { excerpt: '冒頭の文章', thumbnail_url: THUMBNAIL_URL })] })

    render(<TodayPanel />)

    expect(await screen.findByText('冒頭の文章')).toBeInTheDocument()
    expect(screen.getByRole('presentation')).toHaveAttribute('src', THUMBNAIL_URL)
    expect(screen.queryByText('Ruby', TILE)).not.toBeInTheDocument()
  })

  it('画像のない記事では、最初の情報源の名前を枠に出し、読み上げないこと', async () => {
    const sources = [
      { id: 2, name: 'Rails' },
      { id: 1, name: 'Ruby' },
    ]
    stubApi({ articles: [article(1, { sources })] })

    render(<TodayPanel />)

    expect(await screen.findByText('Rails', TILE)).toBeInTheDocument()
    expect(screen.queryByText('Ruby', TILE)).not.toBeInTheDocument()
    expect(screen.queryByRole('presentation')).not.toBeInTheDocument()
  })

  it('画像を読み込めなければ、情報源の名前の枠に替えること', async () => {
    stubApi({ articles: [article(1, { thumbnail_url: THUMBNAIL_URL })] })
    render(<TodayPanel />)

    fireEvent.error(await screen.findByRole('presentation'))

    expect(screen.getByText('Ruby', TILE)).toBeInTheDocument()
    expect(screen.queryByRole('presentation')).not.toBeInTheDocument()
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

  it.each([
    ['waiting', /まだ組んでいません/],
    ['composing', /組んでいる途中/],
    ['not_configured', /設定されていない/],
    ['limit_reached', /上限額を超える/],
    ['failed', /失敗した/],
  ])('紙面が %s なら、新着順の記事と理由を表示すること', async (status, reason) => {
    stubApi({ articles: [article(1)], status })

    render(<TodayPanel />)

    expect(await screen.findByText(reason)).toHaveTextContent('新着順で表示しています')
    expect(screen.getByRole('link', { name: /記事1/ })).toBeInTheDocument()
  })

  it('紙面を返さない古い API でも、新着順の記事を表示すること', async () => {
    const fetchMock = stubApi({})
    fetchMock.mockResolvedValue(Response.json({ date: '2026-01-02', articles: [article(1)] }))

    render(<TodayPanel />)

    expect(await screen.findByRole('link', { name: /記事1/ })).toBeInTheDocument()
  })

  describe('紙面', () => {
    it('一面、主な話題、短信、載せなかった記事を分けて表示し、新着順の記事を出さないこと', async () => {
      const topics = [
        topic(1, [article(1)], { section: 'front' }),
        topic(2, [article(2, { read: true })]),
        topic(3, [article(3)], { section: 'brief', summary: null, reason: null }),
      ]
      stubApi({
        articles: [article(9)],
        edition: edition({
          candidate_count: 4,
          omitted_count: 2,
          topics,
          dropped_articles: [article(4)],
        }),
      })

      render(<TodayPanel />)

      const front = within(await screen.findByRole('region', { name: '一面' }))
      expect(front.getByRole('heading', { name: /見出し1/ })).toBeInTheDocument()
      expect(front.getByText('要約1')).toBeInTheDocument()
      expect(front.getByText('理由1')).toBeInTheDocument()
      expect(
        within(screen.getByRole('region', { name: '主な話題' })).getByText('見出し2'),
      ).toBeInTheDocument()
      expect(
        within(screen.getByRole('region', { name: '短信' })).getByText('見出し3'),
      ).toBeInTheDocument()
      expect(screen.getByText('残り 2件')).toBeInTheDocument()
      expect(screen.getByText(/4件の記事から/)).toBeInTheDocument()
      expect(screen.getByText(/ほかに2件/)).toBeInTheDocument()
      expect(screen.queryByText('記事9')).not.toBeInTheDocument()
      expect(screen.queryByText(/新着順で表示/)).not.toBeInTheDocument()

      await userEvent.click(screen.getByText('載せなかった記事 1件'))
      expect(screen.getByRole('link', { name: /記事4/ })).toBeVisible()
    })

    it('話題を押すと代表の記事を開いて既読にし、ほかの記事は未読のまま残すこと', async () => {
      const topics = [topic(1, [article(1), article(2)])]
      const fetchMock = stubApi({ edition: edition({ topics }) })
      render(<TodayPanel />)

      const link = await screen.findByRole('link', { name: /見出し1/ })
      expect(link).toHaveAttribute('href', 'https://example.com/1')
      expect(screen.getByRole('link', { name: /記事2/ })).toHaveAttribute(
        'href',
        'https://example.com/2',
      )
      await userEvent.click(link)

      expect(screen.getByRole('button', { name: '未読に戻す: 見出し1' })).toBeInTheDocument()
      expect(screen.queryByText('（既読）')).not.toBeInTheDocument()
      await userEvent.click(screen.getByRole('link', { name: /記事2/ }))
      expect(screen.getByText('（既読）')).toBeInTheDocument()
      expect(reactions(fetchMock).map(([, body]) => body)).toEqual([
        { article_id: 1, kind: 'opened' },
        { article_id: 2, kind: 'opened' },
      ])
    })

    it('開かずに既読にでき、保存できなければ未読に戻して理由を表示すること', async () => {
      stubApi({
        edition: edition({ topics: [topic(1, [article(1)])] }),
        react: () => apiError('見つかりません', 404),
      })
      render(<TodayPanel />)

      await userEvent.click(await screen.findByRole('button', { name: '既読にする: 見出し1' }))

      expect(await screen.findByRole('alert')).toHaveTextContent('見つかりません')
      expect(screen.getByRole('button', { name: '既読にする: 見出し1' })).toBeInTheDocument()
    })

    it('LLM の文に HTML があっても、文字として表示すること', async () => {
      const headline = '<img src=x onerror=alert(1)>'
      stubApi({ edition: edition({ topics: [topic(1, [article(1)], { headline })] }) })

      render(<TodayPanel />)

      expect(await screen.findByText(headline)).toBeInTheDocument()
    })

    it('一面がなければ、そのことを表示すること', async () => {
      stubApi({ edition: edition({ topics: [topic(1, [article(1)])] }) })

      render(<TodayPanel />)

      expect(await screen.findByText(/一面にするほどの大きな出来事が/)).toBeInTheDocument()
      expect(screen.queryByRole('region', { name: '一面' })).not.toBeInTheDocument()
    })

    it('載せる話題がなければ、そのことを表示し、進み具合を出さないこと', async () => {
      stubApi({ edition: edition({ dropped_articles: [article(1)] }) })

      render(<TodayPanel />)

      expect(await screen.findByText(/載せる話題がありませんでした/)).toBeInTheDocument()
      expect(screen.queryByRole('progressbar')).not.toBeInTheDocument()
    })

    it('候補が0件なら、新しい記事がないことを表示すること', async () => {
      stubApi({ edition: edition({ candidate_count: 0 }), sources: [{ id: 1, name: 'Ruby' }] })

      render(<TodayPanel />)

      expect(
        await screen.findByText('今日の紙面に載せる新しい記事はありません'),
      ).toBeInTheDocument()
      expect(screen.getByRole('link', { name: 'すべての記事を見る' })).toBeInTheDocument()
    })
  })
})
