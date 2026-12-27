import { screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { HTTPAccessFallbackBoundary } from 'next/dist/client/components/http-access-fallback/error-boundary'
import { beforeEach, describe, expect, it, vi } from 'vitest'

import { SourceEditor } from '@/features/source/components/SourceEditor'
import { SourceForm } from '@/features/source/components/SourceForm'
import { render } from '@/tests/render'

const push = vi.hoisted(() => vi.fn())
vi.mock('next/navigation', async (importOriginal) => ({
  ...(await importOriginal<object>()),
  useRouter: () => ({ push }),
}))

const URL = 'https://example.com/feed'

function stubFetch(...responses: Response[]) {
  const fetchMock = vi.fn<typeof fetch>(async () => responses.shift() ?? Response.error())
  vi.stubGlobal('fetch', fetchMock)
  return fetchMock
}

function requestBody(fetchMock: ReturnType<typeof stubFetch>, index: number) {
  return JSON.parse(fetchMock.mock.calls[index][1]?.body as string)
}

function trialFetch(attributes: object) {
  return Response.json({
    id: 1,
    url: URL,
    finished_at: null,
    item_count: null,
    titles: [],
    error: null,
    ...attributes,
  })
}

beforeEach(() => push.mockReset())

describe('SourceForm', () => {
  it('入力した内容を登録し、一覧へ移ること', async () => {
    const fetchMock = stubFetch(Response.json({}, { status: 201 }))
    render(<SourceForm />)

    await userEvent.type(screen.getByLabelText(/^名前/), 'Ruby')
    await userEvent.type(screen.getByLabelText(/^URL/), URL)
    await userEvent.selectOptions(screen.getByLabelText('取得間隔'), '1時間')
    await userEvent.click(screen.getByRole('button', { name: '登録する' }))

    expect(requestBody(fetchMock, 0)).toEqual({
      name: 'Ruby',
      fetch_method: 'rss',
      url: URL,
      search_query: null,
      fetch_interval_minutes: 60,
      enabled: true,
      read_article_pages: true,
      trending: false,
    })
    expect(push).toHaveBeenCalledWith('/source')
  })

  it('必須の項目が空なら、送信しないこと', async () => {
    const fetchMock = stubFetch()
    render(<SourceForm />)

    await userEvent.click(screen.getByRole('button', { name: '登録する' }))

    expect(screen.getByLabelText(/^名前/)).toBeInvalid()
    expect(screen.getByLabelText(/^名前/)).toHaveFocus()
    expect(screen.getByLabelText(/^名前/)).toHaveAccessibleDescription('名前を入力してください')
    expect(screen.getByLabelText(/^URL/)).toBeInvalid()
    expect(fetchMock).not.toHaveBeenCalled()
  })

  it('Hacker News を選ぶと、検索の条件を登録すること', async () => {
    const fetchMock = stubFetch(Response.json({}, { status: 201 }))
    render(<SourceForm />)

    await userEvent.type(screen.getByLabelText(/^名前/), 'HN')
    await userEvent.click(screen.getByRole('radio', { name: 'Hacker News' }))
    expect(screen.queryByLabelText(/^URL/)).not.toBeInTheDocument()
    await userEvent.type(screen.getByLabelText('検索語'), ' ruby ')
    await userEvent.selectOptions(screen.getByLabelText('検索語を探す場所'), 'リンク先の URL')
    await userEvent.type(screen.getByLabelText(/^ポイントの下限/), '50')
    await userEvent.click(screen.getByRole('button', { name: '登録する' }))

    expect(requestBody(fetchMock, 0)).toEqual({
      name: 'HN',
      fetch_method: 'hacker_news',
      search_query: 'ruby',
      search_attribute: 'url',
      min_points: 50,
      fetch_interval_minutes: null,
      enabled: true,
      read_article_pages: true,
      trending: false,
    })
  })

  it('Web ページを選ぶと、一覧のページの URL とリンクのセレクターを登録すること', async () => {
    const fetchMock = stubFetch(Response.json({}, { status: 201 }))
    render(<SourceForm />)

    await userEvent.type(screen.getByLabelText(/^名前/), 'ニュース')
    await userEvent.click(screen.getByRole('radio', { name: 'Web ページ' }))
    await userEvent.type(screen.getByLabelText(/^一覧のページの URL/), 'https://example.com/news')
    await userEvent.type(screen.getByLabelText(/^記事へのリンクのセレクター/), ' main li a ')
    await userEvent.click(screen.getByRole('button', { name: '登録する' }))

    expect(requestBody(fetchMock, 0)).toEqual({
      name: 'ニュース',
      fetch_method: 'html',
      url: 'https://example.com/news',
      link_selector: 'main li a',
      search_query: null,
      fetch_interval_minutes: null,
      enabled: true,
      read_article_pages: true,
      trending: false,
    })
  })

  it('Web ページのセレクターが空なら、試しに取得しないこと', async () => {
    const fetchMock = stubFetch()
    render(<SourceForm />)

    await userEvent.click(screen.getByRole('radio', { name: 'Web ページ' }))
    await userEvent.type(screen.getByLabelText(/^一覧のページの URL/), 'https://example.com/news')
    await userEvent.click(screen.getByRole('button', { name: '試しに取得する' }))

    expect(screen.getByLabelText(/^記事へのリンクのセレクター/)).toBeInvalid()
    expect(screen.getByLabelText(/^記事へのリンクのセレクター/)).toHaveFocus()
    expect(fetchMock).not.toHaveBeenCalled()
  })

  it.each(['0', '10001'])('ポイントの下限が%sなら、送信しないこと', async (points) => {
    const fetchMock = stubFetch()
    render(<SourceForm />)

    await userEvent.type(screen.getByLabelText(/^名前/), 'HN')
    await userEvent.click(screen.getByRole('radio', { name: 'Hacker News' }))
    await userEvent.type(screen.getByLabelText(/^ポイントの下限/), points)
    await userEvent.click(screen.getByRole('button', { name: '登録する' }))

    expect(screen.getByLabelText(/^ポイントの下限/)).toBeInvalid()
    expect(fetchMock).not.toHaveBeenCalled()
  })

  it('登録に失敗したら、理由を表示して入力を残すこと', async () => {
    const error = { code: 409, message: 'すでに登録されています', details: [] }
    stubFetch(Response.json({ error }, { status: 409 }))
    render(<SourceForm />)

    await userEvent.type(screen.getByLabelText(/^名前/), 'Ruby')
    await userEvent.type(screen.getByLabelText(/^URL/), URL)
    await userEvent.click(screen.getByRole('button', { name: '登録する' }))

    expect(await screen.findByRole('alert')).toHaveTextContent(
      '登録できませんでした: すでに登録されています',
    )
    expect(screen.getByLabelText(/^名前/)).toHaveValue('Ruby')
    expect(screen.getByRole('button', { name: '登録する' })).toBeEnabled()
    expect(push).not.toHaveBeenCalled()
  })

  it('試し取得の終わりを待ち、件数と題名を表示すること', async () => {
    const finished = {
      finished_at: '2026-01-01T00:00:00Z',
      item_count: 3,
      titles: ['記事1', '記事2'],
    }
    const fetchMock = stubFetch(trialFetch({}), trialFetch(finished))
    render(<SourceForm />)

    await userEvent.click(screen.getByRole('button', { name: '試しに取得する' }))
    expect(screen.getByLabelText(/^URL/)).toBeInvalid()
    expect(fetchMock).not.toHaveBeenCalled()
    await userEvent.type(screen.getByLabelText(/^URL/), URL)
    await userEvent.click(screen.getByRole('button', { name: '試しに取得する' }))

    expect(await screen.findByText('取得しています')).toBeInTheDocument()
    expect(
      await screen.findByText('3件の記事を読み取れました', {}, { timeout: 3000 }),
    ).toBeInTheDocument()
    expect(screen.getAllByRole('listitem').map((item) => item.textContent)).toEqual([
      '記事1',
      '記事2',
    ])
    expect(screen.getByText('ほか1件')).toBeInTheDocument()
    expect(requestBody(fetchMock, 0)).toEqual({
      fetch_method: 'rss',
      url: URL,
      search_query: null,
    })
  })

  it('試し取得で記事が0件なら、読み取れたときと区別して表示すること', async () => {
    stubFetch(trialFetch({ finished_at: '2026-01-01T00:00:00Z', item_count: 0 }))
    render(<SourceForm />)

    await userEvent.type(screen.getByLabelText(/^URL/), URL)
    await userEvent.click(screen.getByRole('button', { name: '試しに取得する' }))

    expect(await screen.findByText('記事が見つかりませんでした')).toBeInTheDocument()
    expect(screen.queryByText(/読み取れました/)).not.toBeInTheDocument()
  })

  it('試し取得が失敗したら理由を表示し、URL を変えると消すこと', async () => {
    stubFetch(trialFetch({ finished_at: '2026-01-01T00:00:00Z', error: 'HTTP 404' }))
    render(<SourceForm />)

    await userEvent.type(screen.getByLabelText(/^URL/), URL)
    await userEvent.click(screen.getByRole('button', { name: '試しに取得する' }))
    expect(await screen.findByRole('alert')).toHaveTextContent('HTTP 404')

    await userEvent.type(screen.getByLabelText(/^URL/), '2')
    expect(screen.queryByRole('alert')).not.toBeInTheDocument()
  })
})

describe('SourceEditor', () => {
  it('登録済みの内容を読み込み、変更を送ること', async () => {
    const source = {
      id: 7,
      name: 'Ruby',
      fetch_method: 'rss',
      url: URL,
      search_query: null,
      search_attribute: 'title',
      min_points: null,
      fetch_interval_minutes: 45,
      enabled: false,
      read_article_pages: true,
      trending: false,
    }
    const fetchMock = stubFetch(Response.json(source), Response.json(source))
    render(<SourceEditor id={7} />)

    expect(await screen.findByLabelText(/^名前/)).toHaveValue('Ruby')
    expect(screen.getByLabelText('取得間隔')).toHaveDisplayValue('45分')
    await userEvent.selectOptions(screen.getByLabelText('取得間隔'), '自動（投稿の頻度から決める）')
    await userEvent.click(screen.getByRole('checkbox', { name: /有効にする/ }))
    await userEvent.click(screen.getByRole('checkbox', { name: '記事のページも読む' }))
    await userEvent.click(screen.getByRole('checkbox', { name: 'トレンドの情報源' }))
    await userEvent.click(screen.getByRole('button', { name: '変更する' }))

    expect(fetchMock.mock.calls[1][0]).toBe('/api/v1/source/sources/7')
    expect(requestBody(fetchMock, 1)).toEqual({
      name: 'Ruby',
      url: URL,
      fetch_interval_minutes: null,
      enabled: true,
      read_article_pages: false,
      trending: true,
    })
    expect(push).toHaveBeenCalledWith('/source')
  })

  it('Hacker News の情報源では、検索の条件だけを変え、取得方法は送らないこと', async () => {
    const source = {
      id: 7,
      name: 'HN',
      fetch_method: 'hacker_news',
      url: 'https://example.com/search',
      search_query: 'ruby',
      search_attribute: 'url',
      min_points: 50,
      fetch_interval_minutes: null,
      enabled: true,
      read_article_pages: false,
      trending: false,
    }
    const fetchMock = stubFetch(Response.json(source), Response.json(source))
    render(<SourceEditor id={7} />)

    await userEvent.clear(await screen.findByLabelText('検索語'))
    expect(screen.queryByRole('radio')).not.toBeInTheDocument()
    await userEvent.click(screen.getByRole('button', { name: '変更する' }))

    expect(requestBody(fetchMock, 1)).toEqual({
      name: 'HN',
      search_query: null,
      search_attribute: 'url',
      min_points: 50,
      fetch_interval_minutes: null,
      enabled: true,
      read_article_pages: false,
      trending: false,
    })
  })

  it('Web ページの情報源では、一覧のページの URL とセレクターを変えられること', async () => {
    const source = {
      id: 7,
      name: 'ニュース',
      fetch_method: 'html',
      url: 'https://example.com/news',
      link_selector: 'main li a',
      search_query: null,
      min_points: null,
      fetch_interval_minutes: null,
      enabled: true,
      read_article_pages: true,
      trending: false,
    }
    const fetchMock = stubFetch(Response.json(source), Response.json(source))
    render(<SourceEditor id={7} />)

    const linkSelector = await screen.findByLabelText(/^記事へのリンクのセレクター/)
    expect(linkSelector).toHaveValue('main li a')
    await userEvent.clear(linkSelector)
    await userEvent.type(linkSelector, 'main h3 a')
    await userEvent.click(screen.getByRole('button', { name: '変更する' }))

    expect(requestBody(fetchMock, 1)).toEqual({
      name: 'ニュース',
      url: 'https://example.com/news',
      link_selector: 'main h3 a',
      fetch_interval_minutes: null,
      enabled: true,
      read_article_pages: true,
      trending: false,
    })
  })

  it('読み込めなければ、そのことを表示すること', async () => {
    stubFetch(Response.json({ error: { code: 503, message: '失敗' } }, { status: 503 }))

    render(<SourceEditor id={7} />)

    expect(await screen.findByRole('alert')).toHaveTextContent('情報源を読み込めません: 失敗')
  })

  it('なくなった情報源は、存在しないページとして扱うこと', async () => {
    stubFetch(Response.json({ error: { code: 404, message: '見つかりません' } }, { status: 404 }))

    render(
      <HTTPAccessFallbackBoundary notFound={<p>ページが見つかりません</p>}>
        <SourceEditor id={7} />
      </HTTPAccessFallbackBoundary>,
    )

    expect(await screen.findByText('ページが見つかりません')).toBeInTheDocument()
  })
})
