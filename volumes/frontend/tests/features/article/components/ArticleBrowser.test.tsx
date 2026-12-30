import { fireEvent, screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { withNuqsTestingAdapter } from 'nuqs/adapters/testing'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'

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

let fieldTabs: typeof FIELDS = []

function stubApi(...pages: (object | Response)[]) {
  const articleUrls: string[] = []
  vi.stubGlobal(
    'fetch',
    vi.fn<typeof fetch>(async (input, init) => {
      const url = String(input)
      if (url === '/api/v1/source/sources') return Response.json({ sources: SOURCES })
      if (url === '/api/v1/article/fields') return Response.json({ fields: FIELDS })
      if (url === '/api/v1/article/managed_fields') return Response.json({ fields: FIELDS })
      if (url === '/api/v1/article/field_tab_setting') {
        if (init?.method === 'PUT') {
          const { field_ids: ids } = JSON.parse(String(init.body)) as { field_ids: number[] }
          fieldTabs = FIELDS.filter(({ id }) => ids.includes(id))
        }
        return Response.json({ fields: fieldTabs })
      }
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
  finishSlide(target)
}

function slidingList(target: Element) {
  return target.closest<HTMLElement>('[style*="translateX"]')
}

// jsdom は CSS の transition を動かさないので、滑り終わりの知らせを代わりに送る。
function finishSlide(target: Element) {
  const list = slidingList(target)
  if (list) fireEvent.transitionEnd(list)
}

describe('ArticleBrowser', () => {
  beforeEach(() => {
    localStorage.clear()
    fieldTabs = []
  })
  afterEach(() => {
    vi.restoreAllMocks()
    vi.unstubAllGlobals()
  })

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

  it('タブに出す分野を選んでいなければ、「すべて」に続けて、プルダウンと同じ分野を同じ順で並べること', async () => {
    stubApi()
    renderBrowser('?field=6')

    expect(await screen.findByRole('tab', { name: '園芸', selected: true })).toBeInTheDocument()
    expect(screen.getAllByRole('tab').map(({ textContent }) => textContent)).toEqual([
      'すべて',
      '料理',
      '園芸',
    ])
  })

  it('タブに出す分野を選んでいれば、プルダウンにない分野も含めて、選んだ順に並べること', async () => {
    fieldTabs = [
      { id: 9, name: '天文' },
      { id: 5, name: '料理' },
    ]
    const urls = stubApi()
    renderBrowser()

    const tab = await screen.findByRole('tab', { name: '天文' })
    expect(screen.getAllByRole('tab').map(({ textContent }) => textContent)).toEqual([
      'すべて',
      '天文',
      '料理',
    ])
    const select = within(screen.getByLabelText('分野'))
    expect(await select.findByRole('option', { name: '園芸' })).toBeInTheDocument()
    expect(select.queryByRole('option', { name: '天文' })).not.toBeInTheDocument()

    await userEvent.click(tab)
    await waitFor(() =>
      expect(urls.at(-1)).toBe('/api/v1/article/articles?field_id=9&unread=false'),
    )
  })

  it('タブにない分野をプルダウンで選ぶと、どのタブも選ばず、タブへキーボードで移れること', async () => {
    fieldTabs = [{ id: 5, name: '料理' }]
    stubApi()
    renderBrowser()
    await screen.findByRole('tab', { name: '料理' })

    await userEvent.selectOptions(
      screen.getByLabelText('分野'),
      await screen.findByRole('option', { name: '園芸' }),
    )

    expect(screen.getAllByRole('tab')).toHaveLength(2)
    expect(screen.queryByRole('tab', { selected: true })).not.toBeInTheDocument()
    expect(screen.getByRole('tab', { name: 'すべて' })).toHaveAttribute('tabindex', '0')
    expect(await screen.findByText('条件に合う記事はありません')).toBeVisible()
  })

  it('分野のタブで、ほかの絞り込みを残して切り替え、履歴を増やさないこと', async () => {
    const onUrlUpdate = vi.fn<OnUrlUpdateFunction>()
    const urls = stubApi()
    renderBrowser('?unread=true', onUrlUpdate)

    await userEvent.click(await screen.findByRole('tab', { name: '園芸' }))

    await waitFor(() => expect(urls.at(-1)).toBe('/api/v1/article/articles?field_id=6&unread=true'))
    expect(screen.getByLabelText('分野')).toHaveDisplayValue('園芸')
    expect(onUrlUpdate.mock.lastCall?.[0].queryString).toBe('?unread=true&field=6')
    expect(onUrlUpdate.mock.lastCall?.[0].options.history).toBe('replace')

    await userEvent.click(screen.getByRole('tab', { name: 'すべて' }))
    expect(onUrlUpdate.mock.lastCall?.[0].queryString).toBe('?unread=true')
  })

  it('分野のプルダウンでは、タブも切り替え、履歴を増やすこと', async () => {
    const onUrlUpdate = vi.fn<OnUrlUpdateFunction>()
    stubApi()
    renderBrowser('', onUrlUpdate)

    await userEvent.selectOptions(
      screen.getByLabelText('分野'),
      await screen.findByRole('option', { name: '園芸' }),
    )

    expect(screen.getByRole('tab', { name: '園芸', selected: true })).toBeInTheDocument()
    expect(onUrlUpdate.mock.lastCall?.[0].options.history).toBe('push')
  })

  it('読み進めてから分野のタブを押すと、一覧の先頭へ戻すこと', async () => {
    stubApi()
    renderBrowser()
    const tab = await screen.findByRole('tab', { name: '園芸' })
    const scrollTo = vi.spyOn(window, 'scrollTo')
    vi.spyOn(screen.getByRole('tabpanel'), 'getBoundingClientRect').mockReturnValue(
      new DOMRect(0, -500),
    )

    await userEvent.click(tab)

    expect(scrollTo).toHaveBeenCalledWith(0, -500)
  })

  it('選んだ分野のタブが見えるよう列を動かし、開いたときのほかは滑らかに動かすこと', async () => {
    stubApi()
    const scrollTo = vi.spyOn(Element.prototype, 'scrollTo')
    renderBrowser('?field=6')
    await screen.findByRole('tab', { name: '園芸', selected: true })
    await waitFor(() =>
      expect(scrollTo).toHaveBeenLastCalledWith(expect.objectContaining({ behavior: 'instant' })),
    )

    await userEvent.click(screen.getByRole('tab', { name: '料理' }))

    expect(scrollTo).toHaveBeenLastCalledWith(expect.objectContaining({ behavior: 'smooth' }))
  })

  it('列の最後の「タブを編集」は、タブに数えず、矢印キーでも移らないこと', async () => {
    stubApi()
    renderBrowser()
    const last = await screen.findByRole('tab', { name: '園芸' })
    const edit = screen.getByRole('button', { name: 'タブを編集' })
    expect(last.compareDocumentPosition(edit)).toBe(Node.DOCUMENT_POSITION_FOLLOWING)
    expect(within(screen.getByRole('tablist')).queryByRole('button')).not.toBeInTheDocument()

    await userEvent.click(last)
    await userEvent.keyboard('{ArrowRight}')
    expect(screen.getByRole('tab', { name: 'すべて' })).toHaveFocus()
  })

  it('タブを編集して保存すると、閉じてすぐに替わり、保存せずに閉じると変わらないこと', async () => {
    stubApi()
    renderBrowser()
    const tabNames = () => screen.getAllByRole('tab').map((tab) => tab.textContent)

    await userEvent.click(await screen.findByRole('button', { name: 'タブを編集' }))
    await userEvent.click(await screen.findByRole('button', { name: '料理を外す' }))
    await userEvent.click(screen.getByRole('button', { name: '閉じる' }))
    await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())
    expect(tabNames()).toEqual(['すべて', '料理', '園芸'])

    await userEvent.click(screen.getByRole('button', { name: 'タブを編集' }))
    await userEvent.click(await screen.findByRole('button', { name: '料理を外す' }))
    await userEvent.click(screen.getByRole('button', { name: '保存する' }))
    await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())
    expect(tabNames()).toEqual(['すべて', '園芸'])
  })

  it('左右のスワイプで、タブの順に隣の分野へ移り、履歴を増やさず、先頭へ戻すこと。両端では移らないこと', async () => {
    const urls = stubApi(
      ...[1, 2, 3, 4].map((id) => ({ articles: [article(id)], next_cursor: null })),
    )
    const onUrlUpdate = vi.fn<OnUrlUpdateFunction>()
    renderBrowser('', onUrlUpdate)
    const link = await screen.findByRole('link', { name: /記事1/ })
    await screen.findByRole('tab', { name: '園芸' })
    const scrollTo = vi.spyOn(window, 'scrollTo')

    swipe(link, [100, 0])
    expect(scrollTo).not.toHaveBeenCalled()
    swipe(link, [-100, 0])
    const second = await screen.findByRole('link', { name: /記事2/ })
    expect(onUrlUpdate).toHaveBeenCalledOnce()
    expect(onUrlUpdate.mock.lastCall?.[0].queryString).toBe('?field=5')
    expect(onUrlUpdate.mock.lastCall?.[0].options.history).toBe('replace')
    expect(scrollTo).toHaveBeenCalledWith(0, 0)

    swipe(second, [-100, 0])
    const third = await screen.findByRole('link', { name: /記事3/ })
    expect(screen.getByRole('tab', { name: '園芸', selected: true })).toBeInTheDocument()

    swipe(third, [-100, 0])
    swipe(third, [100, 0])
    await screen.findByRole('link', { name: /記事4/ })
    expect(screen.getByRole('tab', { name: '料理', selected: true })).toBeInTheDocument()
    expect(urls).toHaveLength(4)
  })

  it('タブに出す分野を選んでいれば、スワイプでも、選んだ順に移ること', async () => {
    fieldTabs = [
      { id: 9, name: '天文' },
      { id: 5, name: '料理' },
    ]
    stubApi(...[1, 2, 3].map((id) => ({ articles: [article(id)], next_cursor: null })))
    renderBrowser()
    await screen.findByRole('tab', { name: '天文' })

    swipe(await screen.findByRole('link', { name: /記事1/ }), [-100, 0])
    const second = await screen.findByRole('link', { name: /記事2/ })
    expect(screen.getByRole('tab', { name: '天文', selected: true })).toBeInTheDocument()

    swipe(second, [-100, 0])
    await screen.findByRole('link', { name: /記事3/ })
    expect(screen.getByRole('tab', { name: '料理', selected: true })).toBeInTheDocument()
  })

  describe('スワイプの動き', () => {
    const START = { pointerId: 1, pointerType: 'touch', clientX: 200, clientY: 300 }

    async function renderArticle() {
      stubApi(...[1, 2].map((id) => ({ articles: [article(id)], next_cursor: null })))
      renderBrowser()
      await screen.findByRole('tab', { name: '園芸' })
      return screen.findByRole('link', { name: /記事1/ })
    }

    // jsdom は大きさと位置を計算しない。幅400pxの画面に、幅1000pxの列があるものとする。
    function stubTabLayout(lefts: Record<string, number>): HTMLElement {
      vi.spyOn(HTMLElement.prototype, 'offsetWidth', 'get').mockReturnValue(400)
      vi.spyOn(Element.prototype, 'clientWidth', 'get').mockReturnValue(400)
      vi.spyOn(Element.prototype, 'scrollWidth', 'get').mockReturnValue(1000)
      for (const [name, left] of Object.entries(lefts)) {
        vi.spyOn(screen.getByRole('tab', { name }), 'offsetLeft', 'get').mockReturnValue(left)
      }
      return screen.getByRole('tablist').parentElement!.parentElement!
    }

    it('一覧が指に付いて動き、離すと、タブをすぐに切り替え、前の一覧が滑って出てから次の一覧を出すこと', async () => {
      const link = await renderArticle()

      fireEvent.pointerDown(link, START)
      fireEvent.pointerMove(link, { ...START, clientX: 140 })
      expect(slidingList(link)).toHaveStyle({ transform: 'translateX(-60px)' })

      fireEvent.pointerUp(link, { ...START, clientX: 140 })
      expect(slidingList(link)).toHaveStyle({ transform: 'translateX(-100%)' })
      expect(screen.getByRole('tab', { name: '料理', selected: true })).toBeInTheDocument()
      expect(link).toBeInTheDocument()

      finishSlide(link)
      const next = await screen.findByRole('link', { name: /記事2/ })
      expect(slidingList(next)).toBeNull()
      expect(next.closest('[data-phase]')).toHaveAttribute('data-phase', 'enter-from-right')
    })

    it.each(['すべて', '園芸'])(
      '滑って出ていく間に%sのタブを押したら、その分野を選んだままにすること',
      async (name) => {
        const link = await renderArticle()
        fireEvent.pointerDown(link, START)
        fireEvent.pointerMove(link, { ...START, clientX: 100 })
        fireEvent.pointerUp(link, { ...START, clientX: 100 })

        await userEvent.click(screen.getByRole('tab', { name }))
        finishSlide(link)

        expect(screen.getByRole('tab', { name, selected: true })).toBeInTheDocument()
        expect(slidingList(await screen.findByRole('link', { name: /記事/ }))).toBeNull()
      },
    )

    it('指で動かした割合だけ、移り先のタブを選ばれた見た目に近づけ、列も動かすこと。離すと、残りを進めること', async () => {
      const link = await renderArticle()
      const bar = stubTabLayout({ すべて: 0, 料理: 500, 園芸: 700 })
      const next = screen.getByRole('tab', { name: '料理' })

      fireEvent.pointerDown(link, START)
      fireEvent.pointerMove(link, { ...START, clientX: 100 })
      expect(bar.style.getPropertyValue('--progress')).toBe('25%')
      expect(bar).toHaveAttribute('data-following')
      expect(next).toHaveAttribute('data-next')
      expect(bar.firstElementChild).toHaveProperty('scrollLeft', 125)

      fireEvent.pointerUp(link, { ...START, clientX: 100 })
      expect(bar).not.toHaveAttribute('data-following')
      expect(next).not.toHaveAttribute('data-next')
      expect(bar.firstElementChild).toHaveProperty('scrollLeft', 500)
    })

    it('切り替えずに離すと、タブの色と列を元へ戻すこと', async () => {
      const link = await renderArticle()
      const bar = stubTabLayout({ すべて: 0, 料理: 500, 園芸: 700 })

      fireEvent.pointerDown(link, START)
      fireEvent.pointerMove(link, { ...START, clientX: 100 })
      fireEvent.pointerMove(link, { ...START, clientX: 180 })
      expect(bar.style.getPropertyValue('--progress')).toBe('5%')

      fireEvent.pointerUp(link, { ...START, clientX: 180 })
      expect(bar).not.toHaveAttribute('data-following')
      expect(bar.firstElementChild).toHaveProperty('scrollLeft', 0)
      expect(screen.getByRole('tab', { name: 'すべて', selected: true })).toBeInTheDocument()
    })

    it('隣の分野がない向きでは、一覧だけが少し動いて戻り、タブは動かないこと', async () => {
      const link = await renderArticle()
      const bar = stubTabLayout({ すべて: 0, 料理: 500, 園芸: 700 })

      fireEvent.pointerDown(link, START)
      fireEvent.pointerMove(link, { ...START, clientX: 280 })
      expect(slidingList(link)).toHaveStyle({ transform: 'translateX(10px)' })
      expect(bar.style.getPropertyValue('--progress')).toBe('0%')
      expect(bar.querySelector('[data-next]')).toBeNull()

      fireEvent.pointerUp(link, { ...START, clientX: 280 })
      expect(slidingList(link)).toBeNull()
    })

    it('縦に動かし始めたら、一覧もタブも動かさないこと', async () => {
      const link = await renderArticle()
      const bar = stubTabLayout({ すべて: 0, 料理: 500, 園芸: 700 })

      fireEvent.pointerDown(link, START)
      fireEvent.pointerMove(link, { ...START, clientX: 195, clientY: 280 })
      fireEvent.pointerMove(link, { ...START, clientX: 120, clientY: 260 })

      expect(slidingList(link)).toHaveStyle({ transform: 'translateX(0px)' })
      expect(bar).not.toHaveAttribute('data-following')
    })

    it('視差効果を減らす設定なら、一覧もタブの列も動きを付けずに切り替えること', async () => {
      const scrollTo = vi.spyOn(Element.prototype, 'scrollTo')
      const { matchMedia } = window
      vi.stubGlobal('matchMedia', (query: string) => ({
        ...matchMedia(query),
        matches: query === '(prefers-reduced-motion: reduce)',
      }))
      const link = await renderArticle()

      fireEvent.pointerDown(link, START)
      fireEvent.pointerMove(link, { ...START, clientX: 100 })
      expect(slidingList(link)).toBeNull()
      expect(document.querySelector('[data-following]')).toBeNull()

      fireEvent.pointerUp(link, { ...START, clientX: 100 })
      expect(await screen.findByRole('link', { name: /記事2/ })).toBeInTheDocument()
      expect(slidingList(screen.getByRole('link', { name: /記事2/ }))).toBeNull()
      expect(scrollTo).toHaveBeenLastCalledWith(expect.objectContaining({ behavior: 'instant' }))
    })
  })

  describe('スワイプで切り替えない操作', () => {
    async function expectNoSwitch(field: number, act: (link: Element) => void) {
      stubApi({ articles: [article(1)], next_cursor: null })
      const onUrlUpdate = vi.fn<OnUrlUpdateFunction>()
      renderBrowser(`?field=${field}`, onUrlUpdate)
      const link = await screen.findByRole('link', { name: /記事1/ })
      await screen.findByRole('tab', { name: '料理' })

      act(link)
      await userEvent.click(screen.getByRole('checkbox', { name: '未読だけ' }))

      await waitFor(() => expect(onUrlUpdate).toHaveBeenCalled())
      expect(onUrlUpdate.mock.lastCall?.[0].searchParams.get('field')).toBe(String(field))
    }

    it.each<[string, [number, number], Parameters<typeof swipe>[2]]>([
      ['縦のスクロールが始まった', [-100, 0], { canceled: true }],
      ['縦の動きのほうが大きい', [-100, 120], {}],
      ['横の動きが短い', [-40, 0], {}],
      ['横に動かしてから戻した', [-40, 0], { farthestX: -100 }],
      ['マウスで動かした', [-100, 0], { pointerType: 'mouse' }],
    ])('%sときは、分野を切り替えないこと', async (_, move, options) => {
      await expectNoSwitch(5, (link) => swipe(link, move, options))
    })

    it('画面を拡大しているときは、分野を切り替えないこと', async () => {
      await expectNoSwitch(5, (link) => {
        vi.stubGlobal('visualViewport', { scale: 2 })
        swipe(link, [-100, 0])
        vi.stubGlobal('visualViewport', undefined)
      })
    })

    it('絞り込みの欄の上では、分野を切り替えないこと', async () => {
      await expectNoSwitch(5, () => swipe(screen.getByLabelText('種類'), [-100, 0]))
    })

    it('タブにない分野を選んでいるときは、左右のどちらでも切り替えないこと', async () => {
      fieldTabs = [{ id: 5, name: '料理' }]
      await expectNoSwitch(6, (link) => {
        swipe(link, [-100, 0])
        swipe(link, [100, 0])
      })
    })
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
