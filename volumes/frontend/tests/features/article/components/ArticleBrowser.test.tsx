import { fireEvent, screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { withNuqsTestingAdapter } from 'nuqs/adapters/testing'
import { beforeEach, describe, expect, it, vi } from 'vitest'

import { ArticleBrowser } from '@/features/article/components/ArticleBrowser'
import { rememberChange } from '@/features/article/lib/change'
import { formatDate, formatDay, formatTime } from '@/lib/format'
import { render } from '@/tests/render'

import { apiError, article } from '../articles'

import type { OnUrlUpdateFunction } from 'nuqs/adapters/testing'

const SOURCES = [
  { id: 1, name: 'Ruby' },
  { id: 2, name: 'Rails' },
]

const FIELDS = [
  { id: 5, name: '料理' },
  { id: 6, name: '園芸' },
]

const THUMBNAIL_URL = '/api/v1/article/articles/1/thumbnail'
const TILE = { selector: '[aria-hidden=true] *' }

function stubApi(...pages: (object | Response)[]) {
  const articleUrls: string[] = []
  vi.stubGlobal(
    'fetch',
    vi.fn<typeof fetch>(async (input) => {
      const url = String(input)
      if (url === '/api/v1/source/sources') return Response.json({ sources: SOURCES })
      if (url === '/api/v1/article/fields') return Response.json({ fields: FIELDS })
      articleUrls.push(url)
      const page = pages.shift() ?? { articles: [], next_cursor: null }
      return page instanceof Response ? page : Response.json(page)
    }),
  )
  return articleUrls
}

function stubArticle(attributes: Parameters<typeof article>[1] & { match_excerpt?: string }) {
  stubApi({ articles: [{ ...article(1), ...attributes }], next_cursor: null })
}

function renderBrowser(searchParams = '', onUrlUpdate?: OnUrlUpdateFunction) {
  return render(<ArticleBrowser />, {
    wrapper: withNuqsTestingAdapter({ searchParams, onUrlUpdate, hasMemory: true }),
  })
}

function swipe(
  target: Element,
  [x, y]: [number, number],
  { pointerType = 'touch', canceled = false, farthestX = x } = {},
) {
  const start = { pointerId: 1, pointerType, clientX: 200, clientY: 300 }
  const end = { ...start, clientX: start.clientX + x, clientY: start.clientY + y }
  fireEvent.pointerDown(target, start)
  fireEvent.pointerMove(target, { ...end, clientX: start.clientX + farthestX })
  if (canceled) fireEvent.pointerCancel(target, end)
  else fireEvent.pointerUp(target, end)
}

describe('ArticleBrowser', () => {
  beforeEach(() => localStorage.clear())

  it('URL の絞り込みで記事を読み込むこと', async () => {
    const urls = stubApi({ articles: [article(1)], next_cursor: null })

    renderBrowser('?source=2&unread=true')

    expect(await screen.findByRole('link', { name: /記事1/ })).toBeInTheDocument()
    await waitFor(() => expect(screen.getByLabelText('情報源')).toHaveDisplayValue('Rails'))
    expect(screen.getByRole('checkbox', { name: '未読だけ' })).toBeChecked()
    expect(urls).toEqual(['/api/v1/article/articles?source_id=2&unread=true'])
  })

  it('絞り込みを変えると、URL に残して読み込み直すこと', async () => {
    const onUrlUpdate = vi.fn<OnUrlUpdateFunction>()
    const urls = stubApi(
      { articles: [article(1)], next_cursor: null },
      { articles: [article(2)], next_cursor: null },
    )
    renderBrowser('', onUrlUpdate)

    await userEvent.selectOptions(
      screen.getByLabelText('情報源'),
      await screen.findByRole('option', { name: 'Rails' }),
    )

    expect(await screen.findByRole('link', { name: /記事2/ })).toBeInTheDocument()
    expect(screen.queryByRole('link', { name: /記事1/ })).not.toBeInTheDocument()
    expect(onUrlUpdate.mock.lastCall?.[0].queryString).toBe('?source=2')
    expect(urls.at(-1)).toBe('/api/v1/article/articles?source_id=2&unread=false')
  })

  it('種類と分野で絞り込み、URL に残すこと', async () => {
    const onUrlUpdate = vi.fn<OnUrlUpdateFunction>()
    const urls = stubApi()
    renderBrowser('', onUrlUpdate)

    await userEvent.selectOptions(screen.getByLabelText('種類'), '解説')
    await userEvent.selectOptions(
      screen.getByLabelText('分野'),
      await screen.findByRole('option', { name: '園芸' }),
    )

    expect(await screen.findByText('条件に合う記事はありません')).toBeInTheDocument()
    expect(onUrlUpdate.mock.lastCall?.[0].queryString).toBe('?kind=guide&field=6')
    expect(urls.at(-1)).toBe('/api/v1/article/articles?kind=guide&field_id=6&unread=false')

    await userEvent.selectOptions(screen.getByLabelText('種類'), 'すべての種類')
    expect(onUrlUpdate.mock.lastCall?.[0].queryString).toBe('?field=6')
  })

  it('左右のスワイプで、選択肢の順に隣の分野へ移り、履歴を増やさず、先頭へ戻すこと。両端では移らないこと', async () => {
    const urls = stubApi(
      ...[1, 2, 3, 4].map((id) => ({ articles: [article(id)], next_cursor: null })),
    )
    const onUrlUpdate = vi.fn<OnUrlUpdateFunction>()
    renderBrowser('', onUrlUpdate)
    const link = await screen.findByRole('link', { name: /記事1/ })
    await screen.findByRole('option', { name: '園芸' })

    swipe(link, [100, 0])
    swipe(link, [-100, 0])
    const second = await screen.findByRole('link', { name: /記事2/ })
    expect(onUrlUpdate).toHaveBeenCalledOnce()
    expect(onUrlUpdate.mock.lastCall?.[0].queryString).toBe('?field=5')
    expect(onUrlUpdate.mock.lastCall?.[0].options).toMatchObject({
      history: 'replace',
      scroll: true,
    })

    swipe(second, [-100, 0])
    const third = await screen.findByRole('link', { name: /記事3/ })
    expect(screen.getByRole('combobox', { name: '分野' })).toHaveDisplayValue('園芸')

    swipe(third, [-100, 0])
    swipe(third, [100, 0])
    await screen.findByRole('link', { name: /記事4/ })
    expect(screen.getByRole('combobox', { name: '分野' })).toHaveDisplayValue('料理')
    expect(urls).toHaveLength(4)
  })

  it.each<[string, [number, number], Parameters<typeof swipe>[2]]>([
    ['縦のスクロールが始まった', [-100, 0], { canceled: true }],
    ['縦の動きのほうが大きい', [-100, 120], {}],
    ['横の動きが短い', [-40, 0], {}],
    ['横に動かしてから戻した', [-40, 0], { farthestX: -100 }],
    ['マウスで動かした', [-100, 0], { pointerType: 'mouse' }],
  ])('%sときは、分野を切り替えないこと', async (_, move, options) => {
    stubApi({ articles: [article(1)], next_cursor: null })
    const onUrlUpdate = vi.fn<OnUrlUpdateFunction>()
    renderBrowser('?field=5', onUrlUpdate)
    const link = await screen.findByRole('link', { name: /記事1/ })
    await screen.findByRole('option', { name: '園芸' })

    swipe(link, move, options)
    await userEvent.click(screen.getByRole('checkbox', { name: '未読だけ' }))

    await waitFor(() => expect(onUrlUpdate).toHaveBeenCalled())
    expect(onUrlUpdate.mock.lastCall?.[0].searchParams.get('field')).toBe('5')
  })

  it('種類と分野を表示し、見出しだけのときも出すこと', async () => {
    stubArticle({ kind: 'guide', fields: FIELDS })
    renderBrowser()

    const item = within(await screen.findByRole('listitem'))
    for (const label of ['解説', '料理', '園芸']) expect(item.getByText(label)).toBeInTheDocument()

    await userEvent.click(screen.getByRole('radio', { name: '見出しだけ' }))
    for (const label of ['解説', '料理', '園芸']) expect(item.getByText(label)).toBeInTheDocument()
  })

  it('題名、情報源、公開日を表示すること', async () => {
    stubArticle({})

    renderBrowser('?source=1')

    const item = within(await screen.findByRole('listitem'))
    expect(item.getByRole('link', { name: /記事1/ })).toHaveAttribute('href', '/article/1')
    expect(item.getByText('Ruby', { ignore: TILE.selector })).toBeInTheDocument()
    expect(item.getByText(formatDate('2026-01-02T00:00:00.000Z'))).toHaveAttribute(
      'datetime',
      '2026-01-02T00:00:00.000Z',
    )
  })

  it('日ごとに区切り、行には時刻だけを出し、日付しか分からない記事には時刻を出さないこと', async () => {
    const posted = [
      '2026-01-03T10:20:00.000Z',
      '2026-01-02T12:34:00.000Z',
      '2026-01-02T00:00:00.000Z',
    ].map((date) => ({ published_at: date, posted_at: date }))
    stubApi({
      articles: posted.map((attributes, index) => article(index + 1, attributes)),
      next_cursor: null,
    })

    renderBrowser('?unread=true')

    const first = within(await screen.findByRole('region', { name: formatDay('2026-01-03') }))
    expect(first.getAllByRole('listitem')).toHaveLength(1)
    expect(first.getByText(formatTime('2026-01-03T10:20:00.000Z'))).toBeInTheDocument()
    const [second, third] = within(
      screen.getByRole('region', { name: formatDay('2026-01-02') }),
    ).getAllByRole('listitem')
    expect(within(second).getByText(formatTime('2026-01-02T12:34:00.000Z'))).toBeInTheDocument()
    expect(within(third).queryByRole('time')).not.toBeInTheDocument()
  })

  it('情報源で絞り込むと、日ごとに区切らず、行に日付を出すこと', async () => {
    stubArticle({})

    renderBrowser('?source=1')

    expect(await screen.findByText(formatDate('2026-01-02T00:00:00.000Z'))).toBeInTheDocument()
    expect(screen.queryByRole('heading', { level: 2 })).not.toBeInTheDocument()
  })

  it('冒頭の文章と画像を表示すること', async () => {
    stubArticle({ excerpt: '冒頭の文章', thumbnail_url: THUMBNAIL_URL })

    renderBrowser()

    expect(await screen.findByRole('blockquote')).toHaveTextContent('冒頭の文章')
    expect(screen.getByRole('presentation')).toHaveAttribute('src', THUMBNAIL_URL)
    expect(screen.queryByText('Ruby', TILE)).not.toBeInTheDocument()
  })

  it('要点があれば、冒頭の文章の代わりに出すこと', async () => {
    stubArticle({ excerpt: '冒頭の文章', digest: { title: null, summary: '記事の要点' } })

    renderBrowser()

    expect(await screen.findByText('記事の要点')).toBeInTheDocument()
    expect(screen.queryByRole('blockquote')).not.toBeInTheDocument()
    expect(screen.getAllByText('記事1')).toHaveLength(1)
  })

  it('日本語に訳した題名を出し、元の題名も添えること。見出しだけのときも同じにすること', async () => {
    stubArticle({
      title: 'Ruby Released',
      digest: { title: 'Ruby リリース', summary: '記事の要点' },
    })
    renderBrowser()

    expect(await screen.findByRole('link', { name: /Ruby リリース/ })).toBeInTheDocument()
    expect(screen.getByRole('button', { name: '既読にする: Ruby リリース' })).toBeInTheDocument()
    expect(screen.getByText('Ruby Released')).toBeInTheDocument()

    await userEvent.click(screen.getByRole('radio', { name: '見出しだけ' }))
    expect(screen.getByText('Ruby Released')).toBeInTheDocument()
    expect(screen.queryByText('記事の要点')).not.toBeInTheDocument()
  })

  it('題名だけを訳した記事では、冒頭の文章を出すこと', async () => {
    stubArticle({
      title: 'Ruby Released',
      excerpt: '冒頭の文章',
      digest: { title: 'Ruby リリース', summary: null },
    })

    renderBrowser()

    expect(await screen.findByRole('link', { name: /Ruby リリース/ })).toBeInTheDocument()
    expect(screen.getByText('冒頭の文章')).toBeInTheDocument()
  })

  it('画像のない記事では、最初の情報源の名前を枠に出し、読み上げないこと', async () => {
    stubArticle({
      sources: [
        { id: 2, name: 'Rails' },
        { id: 1, name: 'Ruby' },
      ],
    })

    renderBrowser()

    expect(await screen.findByText('Rails', TILE)).toBeInTheDocument()
    expect(screen.queryByText('Ruby', TILE)).not.toBeInTheDocument()
    expect(screen.queryByRole('presentation')).not.toBeInTheDocument()
  })

  it('画像を読み込めなければ、情報源の名前の枠に替えること', async () => {
    stubArticle({ thumbnail_url: THUMBNAIL_URL })
    renderBrowser()

    fireEvent.error(await screen.findByRole('presentation'))

    expect(screen.getByText('Ruby', TILE)).toBeInTheDocument()
    expect(screen.queryByRole('presentation')).not.toBeInTheDocument()
  })

  it('公開日を並びに使えない記事は、取得した日として表示すること', async () => {
    stubArticle({ published_at: null })

    renderBrowser('?source=1')

    expect(
      await screen.findByText(`${formatDate('2026-01-02T00:00:00.000Z')}に取得`),
    ).toBeInTheDocument()
  })

  it('続きを読み込み、足した記事の先頭へ移り、最後まで来たら知らせること', async () => {
    const urls = stubApi(
      { articles: [article(1), article(2)], next_cursor: 'a_2' },
      { articles: [article(2), article(3)], next_cursor: null },
    )
    renderBrowser()

    await userEvent.click(await screen.findByRole('button', { name: '続きを読み込む' }))

    expect(await screen.findByText('すべて表示しました')).toBeInTheDocument()
    expect(screen.getAllByRole('listitem')).toHaveLength(3)
    expect(screen.getAllByRole('listitem')[2]).toHaveFocus()
    expect(urls.at(-1)).toBe('/api/v1/article/articles?unread=false&cursor=a_2')
  })

  it('続きの読み込みに失敗したら、読み込んだ記事を残し、もう一度試せること', async () => {
    stubApi({ articles: [article(1)], next_cursor: 'a_1' }, apiError('失敗'), {
      articles: [article(2)],
      next_cursor: null,
    })
    renderBrowser()

    await userEvent.click(await screen.findByRole('button', { name: '続きを読み込む' }))
    expect(await screen.findByRole('alert')).toHaveTextContent('続きを読み込めません')
    expect(screen.getByRole('link', { name: /記事1/ })).toBeInTheDocument()

    await userEvent.click(screen.getByRole('button', { name: '続きを読み込む' }))
    expect(await screen.findByRole('link', { name: /記事2/ })).toBeInTheDocument()
  })

  it('未読だけを見ている間に既読にしても、一覧から消さないこと', async () => {
    stubApi({ articles: [article(1)], next_cursor: null }, {})
    renderBrowser('?unread=true')

    await userEvent.click(await screen.findByRole('button', { name: '既読にする: 記事1' }))

    expect(screen.getByRole('button', { name: '未読に戻す: 記事1' })).toBeInTheDocument()
  })

  it('言葉で検索し、ほかの絞り込みと合わせて URL に残すこと', async () => {
    const onUrlUpdate = vi.fn<OnUrlUpdateFunction>()
    const urls = stubApi(
      { articles: [article(1)], next_cursor: null },
      { articles: [article(2)], next_cursor: null },
    )
    renderBrowser('?unread=true', onUrlUpdate)
    await screen.findByRole('link', { name: /記事1/ })

    await userEvent.type(screen.getByRole('searchbox', { name: '検索' }), ' Rails 8 {Enter}')

    expect(await screen.findByRole('link', { name: /記事2/ })).toBeInTheDocument()
    expect(onUrlUpdate.mock.lastCall?.[0].searchParams.get('query')).toBe('Rails 8')
    expect(urls.at(-1)).toBe('/api/v1/article/articles?query=Rails+8&unread=true')
  })

  it('検索すると、題名、元の題名、要点、本文の抜き出しで、合った言葉に印を付けること', async () => {
    stubArticle({
      title: 'Ruby Released',
      digest: { title: '<b>Ruby</b> リリース', summary: 'ＲＵＢＹ の新しい版' },
      match_excerpt: '…手順は ruby の公式の文書にある…',
    })

    renderBrowser('?query=ruby')

    expect(await screen.findByRole('link', { name: '<b>Ruby</b> リリース' })).toBeInTheDocument()
    expect(screen.getAllByRole('mark').map(({ textContent }) => textContent)).toEqual([
      'Ruby',
      'Ruby',
      'ＲＵＢＹ',
      'ruby',
    ])
    expect(screen.getByRole('blockquote')).toHaveTextContent('…手順は ruby の公式の文書にある…')

    await userEvent.click(screen.getByRole('radio', { name: '見出しだけ' }))
    expect(screen.getAllByRole('mark')).toHaveLength(2)
    expect(screen.queryByRole('blockquote')).not.toBeInTheDocument()
  })

  it('検索していなければ、印を付けないこと', async () => {
    stubArticle({ excerpt: '冒頭の文章' })

    renderBrowser('?source=1')

    expect(await screen.findByText('冒頭の文章')).toBeInTheDocument()
    expect(screen.queryByRole('mark')).not.toBeInTheDocument()
  })

  it('検索欄の右端のボタンでも検索できること', async () => {
    const urls = stubApi(
      { articles: [article(1)], next_cursor: null },
      { articles: [article(2)], next_cursor: null },
    )
    renderBrowser()
    await screen.findByRole('link', { name: /記事1/ })

    await userEvent.type(screen.getByRole('searchbox', { name: '検索' }), 'Rails')
    await userEvent.click(screen.getByRole('button', { name: '検索する' }))

    expect(await screen.findByRole('link', { name: /記事2/ })).toBeInTheDocument()
    expect(urls.at(-1)).toContain('query=Rails')
  })

  it('検索して0件なら、そのことを表示し、検索の欄も含めて絞り込みを外せること', async () => {
    stubApi({ articles: [], next_cursor: null }, { articles: [article(1)], next_cursor: null })
    renderBrowser('?query=Rails')

    expect(await screen.findByText('「Rails」に合う記事は見つかりません')).toBeInTheDocument()
    await userEvent.click(screen.getByRole('button', { name: '絞り込みを外す' }))

    expect(await screen.findByRole('link', { name: /記事1/ })).toBeInTheDocument()
    expect(screen.getByRole('searchbox', { name: '検索' })).toHaveValue('')
  })

  it('見出しだけに切り替えると、画像と冒頭の文章を隠し、次に開いたときも保つこと。続けてキーで移れること', async () => {
    const page = {
      articles: [article(1, { excerpt: '冒頭の文章', thumbnail_url: THUMBNAIL_URL })],
      next_cursor: null,
    }
    stubApi(page, page)
    const { unmount } = renderBrowser()
    await screen.findByText('冒頭の文章')

    await userEvent.click(screen.getByRole('radio', { name: '見出しだけ' }))

    expect(screen.getByRole('link', { name: /記事1/ })).toBeInTheDocument()
    expect(screen.queryByText('冒頭の文章')).not.toBeInTheDocument()
    expect(screen.queryByRole('presentation')).not.toBeInTheDocument()
    await userEvent.keyboard('j')
    expect(screen.getByRole('link', { name: /記事1/ })).toHaveFocus()

    unmount()
    renderBrowser()
    expect(await screen.findByRole('link', { name: /記事1/ })).toBeInTheDocument()
    expect(screen.getByRole('radio', { name: '見出しだけ' })).toBeChecked()
  })

  it('絞り込んで0件なら、絞り込みを外せること', async () => {
    stubApi({ articles: [], next_cursor: null }, { articles: [article(1)], next_cursor: null })
    renderBrowser('?unread=true')

    expect(await screen.findByText('未読の記事はありません')).toBeInTheDocument()
    await userEvent.click(screen.getByRole('button', { name: '絞り込みを外す' }))

    expect(await screen.findByRole('link', { name: /記事1/ })).toBeInTheDocument()
  })

  it('読み込めなければ、そのことを表示すること', async () => {
    stubApi(apiError('失敗'))

    renderBrowser()

    expect(await screen.findByRole('alert')).toHaveTextContent('記事を読み込めません')
  })

  it('記事を開いてから戻ると、読み込み直さずに、開いた記事へ移ること。記事を読む画面での変更も出すこと', async () => {
    const urls = stubApi(
      { articles: [article(1), article(2)], next_cursor: 'a_2' },
      { articles: [article(3)], next_cursor: null },
    )
    const { unmount } = renderBrowser('?unread=true')
    await userEvent.click(await screen.findByRole('button', { name: '続きを読み込む' }))
    await userEvent.click(await screen.findByRole('link', { name: /記事3/ }))
    unmount()
    rememberChange(3, { read: false, saved: true })

    renderBrowser('?unread=true')

    const link = screen.getByRole('link', { name: /記事3/ })
    await waitFor(() => expect(link).toHaveFocus())
    expect(screen.getByRole('button', { name: '既読にする: 記事3' })).toBeInTheDocument()
    expect(
      screen.getByRole('button', { name: '「あとで読む」から外す: 記事3' }),
    ).toBeInTheDocument()
    expect(urls).toHaveLength(2)
  })

  it('記事を開いてから、ナビゲーションで一覧を開くと、読み込み直すこと', async () => {
    const urls = stubApi(
      { articles: [article(1)], next_cursor: null },
      { articles: [article(2)], next_cursor: null },
    )
    const { unmount } = renderBrowser()
    await userEvent.click(await screen.findByRole('link', { name: /記事1/ }))
    unmount()
    window.history.pushState(null, '')

    renderBrowser()

    expect(await screen.findByRole('link', { name: /記事2/ })).toBeInTheDocument()
    expect(urls).toHaveLength(2)
  })
})
