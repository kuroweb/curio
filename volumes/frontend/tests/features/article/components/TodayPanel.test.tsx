import { screen, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'

import { TodayPanel } from '@/features/article/components/TodayPanel'
import { formatDay } from '@/lib/format'
import { render } from '@/tests/render'

import { apiError, article, edition, topic } from '../articles'

interface Stub {
  topics?: ReturnType<typeof topic>[] | null
  sources?: object[]
  react?: () => Response
}

function stubApi({ topics = null, sources = [], react = () => Response.json({}) }: Stub) {
  const latest = topics && edition(topics, { previous_issued_on: '2025-12-30' })
  const fetchMock = vi.fn<typeof fetch>(async (path, init) => {
    if (init?.method === 'POST') return react()
    if (path === '/api/v1/source/sources') return Response.json({ sources })
    return Response.json({ edition: latest })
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
  it('紙面の日付、残りの件数、一面、主な話題、短信を表示すること', async () => {
    stubApi({
      topics: [
        topic(1, [article(1)], { section: 'front' }),
        topic(2, [article(2, { read: true })]),
        topic(3, [article(3)], { section: 'brief', summary: null, reason: null }),
      ],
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
    expect(screen.getByText(formatDay('2026-01-02'))).toHaveAttribute('datetime', '2026-01-02')
    expect(screen.getByText('残り 2件')).toBeInTheDocument()
    expect(screen.getByRole('progressbar')).toHaveAttribute('value', '1')
  })

  it('前の紙面と、過去の紙面の一覧へ移れ、後の紙面へのリンクを出さないこと', async () => {
    stubApi({ topics: [topic(1, [article(1)])] })

    render(<TodayPanel />)

    expect(await screen.findByRole('link', { name: '過去の紙面' })).toHaveAttribute(
      'href',
      '/article/edition',
    )
    expect(screen.getByRole('link', { name: /前の紙面/ })).toHaveAttribute(
      'href',
      '/article/edition/2025-12-30',
    )
    expect(screen.queryByRole('link', { name: /次の紙面/ })).not.toBeInTheDocument()
  })

  it('一面がなければ、一面の枠を出さないこと', async () => {
    stubApi({ topics: [topic(1, [article(1)])] })

    render(<TodayPanel />)

    expect(await screen.findByRole('region', { name: '主な話題' })).toBeInTheDocument()
    expect(screen.queryByRole('region', { name: '一面' })).not.toBeInTheDocument()
  })

  it('話題を押すと代表の記事を開いて既読にし、ほかの記事は未読のまま残すこと', async () => {
    const fetchMock = stubApi({ topics: [topic(1, [article(1), article(2)])] })
    render(<TodayPanel />)

    const link = await screen.findByRole('link', { name: /見出し1/ })
    expect(link).toHaveAttribute('href', 'https://example.com/1')
    expect(screen.getByRole('link', { name: /記事2/ })).toHaveAttribute(
      'href',
      'https://example.com/2',
    )
    await userEvent.click(link)

    expect(screen.getByRole('button', { name: '未読に戻す: 見出し1' })).toBeInTheDocument()
    expect(screen.getByText('すべて読み終わりました')).toBeInTheDocument()
    expect(screen.queryByText('（既読）')).not.toBeInTheDocument()
    await userEvent.click(screen.getByRole('link', { name: /記事2/ }))
    expect(screen.getByText('（既読）')).toBeInTheDocument()
    expect(reactions(fetchMock)).toEqual([
      ['/api/v1/feedback/reactions', { article_id: 1, kind: 'opened' }],
      ['/api/v1/feedback/reactions', { article_id: 2, kind: 'opened' }],
    ])
  })

  it('開かずに既読にし、未読に戻せること', async () => {
    const fetchMock = stubApi({ topics: [topic(1, [article(1)])] })
    render(<TodayPanel />)

    await userEvent.click(await screen.findByRole('button', { name: '既読にする: 見出し1' }))
    await userEvent.click(await screen.findByRole('button', { name: '未読に戻す: 見出し1' }))

    expect(await screen.findByText('残り 1件')).toBeInTheDocument()
    expect(reactions(fetchMock).map(([, body]) => body.kind)).toEqual(['read', 'unread'])
  })

  it('既読を保存できなければ、未読に戻して理由を表示すること', async () => {
    stubApi({
      topics: [topic(1, [article(1)])],
      react: () => apiError('見つかりません', 404),
    })
    render(<TodayPanel />)

    await userEvent.click(await screen.findByRole('button', { name: '既読にする: 見出し1' }))

    expect(await screen.findByRole('alert')).toHaveTextContent('見つかりません')
    expect(screen.getByText('残り 1件')).toBeInTheDocument()
    expect(screen.getByRole('button', { name: '既読にする: 見出し1' })).toBeInTheDocument()
  })

  it('LLM の文に HTML があっても、文字として表示すること', async () => {
    const headline = '<img src=x onerror=alert(1)>'
    stubApi({ topics: [topic(1, [article(1)], { headline })] })

    render(<TodayPanel />)

    expect(await screen.findByText(headline)).toBeInTheDocument()
  })

  it('紙面がまだ1つもなければ、そのことを表示し、すべての記事へ案内すること', async () => {
    stubApi({ sources: [{ id: 1, name: 'Ruby' }] })

    render(<TodayPanel />)

    expect(await screen.findByText('紙面はまだありません')).toBeInTheDocument()
    expect(screen.getByRole('link', { name: 'すべての記事を見る' })).toHaveAttribute(
      'href',
      '/article',
    )
    expect(screen.queryByRole('progressbar')).not.toBeInTheDocument()
    expect(screen.queryByRole('alert')).not.toBeInTheDocument()
  })

  it('紙面に話題がなければ、紙面の日付とともにそのことを表示すること', async () => {
    stubApi({ topics: [], sources: [{ id: 1, name: 'Ruby' }] })

    render(<TodayPanel />)

    expect(await screen.findByText('この日の話題はありません')).toBeInTheDocument()
    expect(screen.getByText(formatDay('2026-01-02'))).toBeInTheDocument()
    expect(screen.queryByRole('progressbar')).not.toBeInTheDocument()
  })

  it('情報源が1件もなければ、登録へ案内すること', async () => {
    stubApi({})

    render(<TodayPanel />)

    expect(await screen.findByRole('link', { name: '情報源を登録する' })).toHaveAttribute(
      'href',
      '/source/new',
    )
  })

  it('読み込めなければそのことを表示し、もう一度読み込めること', async () => {
    const fetchMock = stubApi({ topics: [topic(1, [article(1)])] })
    fetchMock.mockResolvedValueOnce(apiError('失敗'))
    render(<TodayPanel />)

    expect(await screen.findByRole('alert')).toHaveTextContent('紙面を読み込めません')
    await userEvent.click(screen.getByRole('button', { name: 'もう一度読み込む' }))

    expect(await screen.findByText('残り 1件')).toBeInTheDocument()
    expect(screen.queryByRole('alert')).not.toBeInTheDocument()
  })
})
