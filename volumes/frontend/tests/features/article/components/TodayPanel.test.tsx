import { act, fireEvent, screen, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'

import { TodayPanel } from '@/features/article/components/TodayPanel'
import { rememberChange } from '@/features/article/lib/change'
import { formatDay } from '@/lib/format'
import { render } from '@/tests/render'

import { apiError, article, edition, topic } from '../articles'

vi.mock('next/navigation', () => ({ useRouter: () => ({}) }))

const THUMBNAIL_URL = '/api/v1/article/articles/1/thumbnail'
const TILE = { selector: '[aria-hidden=true] *' }

interface Stub {
  topics?: ReturnType<typeof topic>[] | null
  sources?: object[]
  react?: () => Response
  save?: () => Response
}

function stubApi({
  topics = null,
  sources = [],
  react = () => Response.json({}),
  save = () => new Response(null, { status: 204 }),
}: Stub) {
  const latest = topics && edition(topics, { previous_issued_on: '2025-12-30' })
  const fetchMock = vi.fn<typeof fetch>(async (path, init) => {
    if (init?.method === 'POST') return react()
    if (init?.method === 'PUT' || init?.method === 'DELETE') return save()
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
  it('紙面の日付、一面、主な話題、その他の話題を表示すること', async () => {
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
      within(screen.getByRole('region', { name: 'その他の話題' })).getByText('見出し3'),
    ).toBeInTheDocument()
    expect(screen.getByText(formatDay('2026-01-02'))).toHaveAttribute('datetime', '2026-01-02')
  })

  it('上と下から前の紙面へ移れ、後の紙面へのリンクを出さないこと', async () => {
    stubApi({ topics: [topic(1, [article(1)])] })

    render(<TodayPanel />)

    const links = await screen.findAllByRole('link', { name: /^前の日/ })
    expect(links.map((link) => link.getAttribute('href'))).toEqual([
      '/article/edition/2025-12-30',
      '/article/edition/2025-12-30',
    ])
    expect(screen.queryByRole('link', { name: /^次の日/ })).not.toBeInTheDocument()
  })

  it('その他の話題は10件まで出し、残りを開くと、足した先頭へ移り、そこからキーで続けられること', async () => {
    const briefs = Array.from({ length: 12 }, (_, index) =>
      topic(index + 1, [article(index + 1)], { section: 'brief', summary: null, reason: null }),
    )
    stubApi({ topics: briefs })
    render(<TodayPanel />)

    const section = within(await screen.findByRole('region', { name: 'その他の話題' }))
    expect(section.getAllByRole('article')).toHaveLength(10)
    await userEvent.click(section.getByRole('button', { name: 'その他の話題をあと2件見る' }))

    expect(section.getAllByRole('article')).toHaveLength(12)
    expect(section.getAllByRole('article')[10]).toHaveFocus()
    await userEvent.keyboard('m')
    expect(section.getByRole('button', { name: '未読に戻す: 見出し11' })).toBeInTheDocument()
    await userEvent.keyboard('j')
    expect(section.getByRole('link', { name: /見出し12/ })).toHaveFocus()
    expect(section.queryByRole('button', { name: /その他の話題をあと/ })).not.toBeInTheDocument()
  })

  it('「あとで読む」に入れ、外せること。既読は変えないこと', async () => {
    const fetchMock = stubApi({ topics: [topic(1, [article(1)])] })
    render(<TodayPanel />)

    await userEvent.click(await screen.findByRole('button', { name: 'あとで読む: 見出し1' }))
    await userEvent.click(
      await screen.findByRole('button', { name: '「あとで読む」から外す: 見出し1' }),
    )

    expect(await screen.findByRole('button', { name: 'あとで読む: 見出し1' })).toBeInTheDocument()
    expect(screen.getByRole('button', { name: '既読にする: 見出し1' })).toBeInTheDocument()
    expect(
      fetchMock.mock.calls
        .filter(([path]) => String(path).includes('saved_articles'))
        .map(([path, init]) => [path, init?.method]),
    ).toEqual([
      ['/api/v1/article/saved_articles/1', 'PUT'],
      ['/api/v1/article/saved_articles/1', 'DELETE'],
    ])
  })

  it('「あとで読む」に入れられなければ、元に戻して理由を表示すること', async () => {
    stubApi({
      topics: [topic(1, [article(1)])],
      save: () => apiError('見つかりません', 404),
    })
    render(<TodayPanel />)

    await userEvent.click(await screen.findByRole('button', { name: 'あとで読む: 見出し1' }))

    expect(await screen.findByRole('alert')).toHaveTextContent(
      '「あとで読む」を変えられませんでした: 見つかりません',
    )
    expect(screen.getByRole('button', { name: 'あとで読む: 見出し1' })).toBeInTheDocument()
  })

  it('一面がなければ、一面の枠を出さないこと', async () => {
    stubApi({ topics: [topic(1, [article(1)])] })

    render(<TodayPanel />)

    expect(await screen.findByRole('region', { name: '主な話題' })).toBeInTheDocument()
    expect(screen.queryByRole('region', { name: '一面' })).not.toBeInTheDocument()
  })

  it('一面の記事に画像がなければ、情報源の名前の枠を出さず、主な話題とその他の話題には出すこと', async () => {
    stubApi({
      topics: [
        topic(1, [article(1)], { section: 'front' }),
        topic(2, [article(2)]),
        topic(3, [article(3)], { section: 'brief', summary: null, reason: null }),
      ],
    })

    render(<TodayPanel />)

    const front = within(await screen.findByRole('region', { name: '一面' }))
    expect(front.getByRole('heading', { name: /見出し1/ })).toBeInTheDocument()
    expect(front.queryByText('Ruby', TILE)).not.toBeInTheDocument()
    expect(front.queryByRole('presentation')).not.toBeInTheDocument()
    for (const name of ['主な話題', 'その他の話題']) {
      expect(
        within(screen.getByRole('region', { name })).getByText('Ruby', TILE),
      ).toBeInTheDocument()
    }
  })

  it('その他の話題の画像を表示し、読み込めなければ、情報源の名前の枠に替えること', async () => {
    const attributes = { section: 'brief', summary: null, reason: null } as const
    stubApi({ topics: [topic(1, [article(1, { thumbnail_url: THUMBNAIL_URL })], attributes)] })
    render(<TodayPanel />)

    const image = await screen.findByRole('presentation')
    expect(image).toHaveAttribute('src', THUMBNAIL_URL)
    fireEvent.error(image)

    expect(screen.queryByRole('presentation')).not.toBeInTheDocument()
    expect(screen.getByText('Ruby', TILE)).toBeInTheDocument()
  })

  it('一面の画像を表示し、読み込めなければ、情報源の名前の枠に替えずに消すこと', async () => {
    stubApi({
      topics: [topic(1, [article(1, { thumbnail_url: THUMBNAIL_URL })], { section: 'front' })],
    })
    render(<TodayPanel />)

    const image = await screen.findByRole('presentation')
    expect(image).toHaveAttribute('src', THUMBNAIL_URL)
    fireEvent.error(image)

    expect(screen.queryByRole('presentation')).not.toBeInTheDocument()
    expect(screen.queryByText('Ruby', TILE)).not.toBeInTheDocument()
  })

  it('話題を新しいタブで開くと代表の記事を既読の見た目にし、ほかの記事は未読のまま残すこと。記録は開いた先に任せること', async () => {
    const fetchMock = stubApi({ topics: [topic(1, [article(1), article(2)])] })
    render(<TodayPanel />)

    const link = await screen.findByRole('link', { name: /見出し1/ })
    expect(link).toHaveAttribute('href', '/article/1')
    expect(screen.getByRole('link', { name: /記事2/ })).toHaveAttribute('href', '/article/2')
    fireEvent.click(link, { metaKey: true })

    expect(screen.getByRole('button', { name: '未読に戻す: 見出し1' })).toBeInTheDocument()
    expect(screen.queryByText('（既読）')).not.toBeInTheDocument()
    fireEvent.click(screen.getByRole('link', { name: /記事2/ }), { metaKey: true })
    expect(screen.getByText('（既読）')).toBeInTheDocument()
    expect(reactions(fetchMock)).toEqual([])
  })

  it('話題を同じタブで開くときは、画面が移る前に見た目を変えないこと', async () => {
    stubApi({ topics: [topic(1, [article(1)])] })
    render(<TodayPanel />)

    await userEvent.click(await screen.findByRole('link', { name: /見出し1/ }))

    expect(screen.getByRole('button', { name: '既読にする: 見出し1' })).toBeInTheDocument()
  })

  it('紙面に戻ると、読み込み直す前から、記事を読む画面での変更を出すこと', async () => {
    stubApi({ topics: [topic(1, [article(21)]), topic(2, [article(22)])] })
    const { unmount } = render(<TodayPanel />)
    await screen.findByRole('button', { name: '既読にする: 見出し2' })
    unmount()
    rememberChange(22, { read: true })
    window.history.replaceState(
      { curioReturn: { names: ['today'], scrollY: 0, itemIndex: -1 } },
      '',
    )
    vi.stubGlobal('fetch', () => new Promise(() => {}))

    render(<TodayPanel />)

    expect(screen.getByRole('button', { name: '未読に戻す: 見出し2' })).toBeInTheDocument()
    expect(screen.getByRole('button', { name: '既読にする: 見出し1' })).toBeInTheDocument()
    window.history.replaceState(null, '')
  })

  it('開かずに既読にし、未読に戻せること', async () => {
    const fetchMock = stubApi({ topics: [topic(1, [article(1)])] })
    render(<TodayPanel />)

    await userEvent.click(await screen.findByRole('button', { name: '既読にする: 見出し1' }))
    await userEvent.click(await screen.findByRole('button', { name: '未読に戻す: 見出し1' }))

    expect(await screen.findByRole('button', { name: '既読にする: 見出し1' })).toBeInTheDocument()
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
    expect(screen.queryByRole('alert')).not.toBeInTheDocument()
  })

  it('紙面に話題がなければ、紙面の日付とともにそのことを表示すること', async () => {
    stubApi({ topics: [], sources: [{ id: 1, name: 'Ruby' }] })

    render(<TodayPanel />)

    expect(await screen.findByText('この日の話題はありません')).toBeInTheDocument()
    expect(screen.getByText(formatDay('2026-01-02'))).toBeInTheDocument()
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

    expect(await screen.findByRole('link', { name: /見出し1/ })).toBeInTheDocument()
    expect(screen.queryByRole('alert')).not.toBeInTheDocument()
  })

  it('もう一度読み込んでいる間は、そのことをボタンに表示し、また失敗すれば押し直せること', async () => {
    const fetchMock = stubApi({})
    fetchMock.mockResolvedValueOnce(apiError('失敗'))
    render(<TodayPanel />)
    const button = await screen.findByRole('button', { name: 'もう一度読み込む' })
    const { promise, resolve } = Promise.withResolvers<Response>()
    fetchMock.mockReturnValueOnce(promise)

    await userEvent.click(button)

    expect(button).toHaveAccessibleName('読み込み中')
    expect(button).toHaveFocus()
    resolve(apiError('また失敗'))
    expect(await screen.findByRole('button', { name: 'もう一度読み込む' })).toHaveFocus()
    expect(screen.getByRole('alert')).toHaveTextContent('また失敗')
  })

  it('もう一度読み込んでいる途中で定期の読み込みに替わっても、終わるまで読み込み中と表示すること', async () => {
    const fetchMock = stubApi({ topics: [topic(1, [article(1)])] })
    fetchMock.mockResolvedValueOnce(apiError('失敗'))
    render(<TodayPanel />)
    const button = await screen.findByRole('button', { name: 'もう一度読み込む' })
    const { promise, resolve } = Promise.withResolvers<Response>()
    fetchMock.mockImplementationOnce(
      (_, init) =>
        new Promise((_, reject) => {
          const { signal } = init as { signal: AbortSignal }
          signal.addEventListener('abort', () => reject(signal.reason))
        }),
    )
    fetchMock.mockReturnValueOnce(promise)

    await userEvent.click(button)
    await act(async () => document.dispatchEvent(new Event('visibilitychange')))

    expect(fetchMock).toHaveBeenCalledTimes(3)
    expect(button).toHaveAccessibleName('読み込み中')
    resolve(apiError('また失敗'))
    expect(await screen.findByRole('button', { name: 'もう一度読み込む' })).toBeInTheDocument()
  })
})
