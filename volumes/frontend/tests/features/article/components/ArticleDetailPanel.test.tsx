import { fireEvent, screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { HTTPAccessFallbackBoundary } from 'next/dist/client/components/http-access-fallback/error-boundary'
import { AppRouterContext } from 'next/dist/shared/lib/app-router-context.shared-runtime'
import { describe, expect, it, vi } from 'vitest'

import type { Edition } from '@/features/article/api/types'
import { ArticleDetailPanel } from '@/features/article/components/ArticleDetailPanel'
import { ArticleLink } from '@/features/article/components/ArticleLink'
import { EditionView } from '@/features/article/components/EditionView'
import { render } from '@/tests/render'

import { apiError, article, articleDetail } from '../articles'

import type { AppRouterInstance } from 'next/dist/shared/lib/app-router-context.shared-runtime'

type EditionArticle = Edition['topics'][number]['articles'][number]

const DETAILED_DIGEST_PATH = '/api/v1/article/articles/1/detailed_digest'
const TRANSLATION_PATH = '/api/v1/article/articles/1/translation'
const AID = { available: true, status: 'succeeded', error: null }
const NO_AID = { ...AID, available: false, status: null, body: null, points: [], terms: [] }
const DETAILED_DIGEST = { ...AID, points: ['書いてあること'], novelty: null, terms: [] }
const TRANSLATION = { ...AID, body: '<h1>訳した節</h1><p>訳した段落</p>' }

function stubApi(
  respond: () => Response,
  react: () => Response = () => Response.json({}),
  aided = false,
) {
  const fetchMock = vi.fn<typeof fetch>(async (input, init) => {
    if (input === DETAILED_DIGEST_PATH) return Response.json(aided ? DETAILED_DIGEST : NO_AID)
    if (input === TRANSLATION_PATH) return Response.json(aided ? TRANSLATION : NO_AID)
    return init?.method === 'POST' ? react() : respond()
  })
  vi.stubGlobal('fetch', fetchMock)
  return fetchMock
}

function renderPanel(attributes: Parameters<typeof articleDetail>[1] = {}, react?: () => Response) {
  const fetchMock = stubApi(() => Response.json(articleDetail(1, attributes)), react)
  renderWithRouter()
  return fetchMock
}

function renderWithRouter() {
  const router = { back: vi.fn(), prefetch: vi.fn(), push: vi.fn() } as unknown as AppRouterInstance
  render(
    <AppRouterContext value={router}>
      <HTTPAccessFallbackBoundary notFound={<p>見つかりません</p>}>
        <ArticleDetailPanel id='1' />
      </HTTPAccessFallbackBoundary>
    </AppRouterContext>,
  )
  return router
}

function clickLink(link: HTMLElement, init: MouseEventInit = {}) {
  // jsdom は画面を移れないので、部品が処理したあとに既定の動きを止める。
  window.addEventListener('click', (event) => event.preventDefault(), { once: true })
  fireEvent.click(link, init)
}

describe('ArticleDetailPanel', () => {
  it('題名、要点、本文を表示し、元の記事へのリンクを上と下に出すこと', async () => {
    const fetchMock = renderPanel({
      title: 'Ruby Released',
      digest: { title: 'Ruby リリース', summary: '記事の要点' },
      excerpt: '冒頭',
      body: '<h1>節</h1><p>段落</p><ol><li><p>手順</p><ul><li>補足</li></ul></li></ol>',
    })

    expect(
      await screen.findByRole('heading', { level: 1, name: 'Ruby リリース' }),
    ).toBeInTheDocument()
    expect(screen.getByText('Ruby Released')).toBeInTheDocument()
    expect(screen.getByText('記事の要点')).toBeInTheDocument()
    expect(screen.getByRole('heading', { level: 2, name: '節' })).toBeInTheDocument()
    expect(screen.getByText('段落')).toBeInTheDocument()
    expect(
      within(screen.getByText('手順').closest('ol')!).getByText('補足').closest('ul'),
    ).toBeInTheDocument()
    expect(screen.queryByText('冒頭')).not.toBeInTheDocument()
    const links = screen.getAllByRole('link', { name: /元の記事を開く/ })
    expect(links).toHaveLength(2)
    for (const link of links) expect(link).toHaveAttribute('href', 'https://example.com/1')
    expect(fetchMock.mock.calls[0][0]).toBe('/api/v1/article/articles/1')
    expect(document.title).toBe('Ruby リリース | curio')
  })

  it('本文の前に、日本語訳の切り替えと、押すと開く詳しい要点を出すこと', async () => {
    const digest = { title: null, summary: '記事の要点' }
    const detail = articleDetail(1, { digest, body: '<h2>Section</h2><p>Paragraph</p>' })
    stubApi(() => Response.json(detail), undefined, true)
    renderWithRouter()

    const translated = await screen.findByText('訳した段落')
    await userEvent.click(await screen.findByRole('button', { name: '詳しい要点' }))
    const point = screen.getByText('書いてあること')
    const languages = screen.getByRole('radiogroup', { name: '本文の言語' })
    const order = [screen.getByText('記事の要点'), languages, point, translated]
    for (const [index, element] of order.slice(1).entries())
      expect(order[index].compareDocumentPosition(element)).toBe(Node.DOCUMENT_POSITION_FOLLOWING)
    expect(screen.getByRole('heading', { level: 2, name: '訳した節' })).toBeInTheDocument()

    await userEvent.click(screen.getByRole('radio', { name: '原文' }))
    expect(screen.getByRole('heading', { level: 2, name: 'Section' })).toBeInTheDocument()
  })

  it('記事を待たずに、日本語訳の状況も読み込むこと', async () => {
    const fetchMock = vi.fn<typeof fetch>(() => new Promise(() => {}))
    vi.stubGlobal('fetch', fetchMock)
    renderWithRouter()

    await waitFor(() =>
      expect(fetchMock.mock.calls.map(([path]) => path)).toContain(TRANSLATION_PATH),
    )
  })

  it('開くと既読を1回だけ記録し、未読に戻せること', async () => {
    const fetchMock = renderPanel()

    await userEvent.click(await screen.findByRole('button', { name: '未読に戻す: 記事1' }))

    expect(await screen.findByRole('button', { name: '既読にする: 記事1' })).toBeInTheDocument()
    const kinds = fetchMock.mock.calls
      .filter(([, init]) => init?.method === 'POST')
      .map(([, init]) => JSON.parse(init?.body as string).kind)
    expect(kinds).toEqual(['opened', 'unread'])
  })

  it('既読を保存できなければ、未読に戻して理由を表示すること', async () => {
    renderPanel({}, () => apiError('失敗'))

    expect(await screen.findByRole('alert')).toHaveTextContent('既読の状態を保存できませんでした')
    expect(screen.getByRole('button', { name: '既読にする: 記事1' })).toBeInTheDocument()
  })

  it('本文がなければ、冒頭の文章と、本文がないことを表示すること', async () => {
    const fetchMock = renderPanel({ excerpt: '冒頭の文章' })

    expect(await screen.findByRole('blockquote')).toHaveTextContent('冒頭の文章')
    expect(screen.getByText('この記事の本文は取得できていません')).toBeInTheDocument()
    expect(fetchMock.mock.calls.map(([path]) => path)).not.toContain(DETAILED_DIGEST_PATH)
    expect(screen.queryByRole('radio')).not.toBeInTheDocument()
  })

  it('途中で切れた本文では、続きが元の記事にあることを表示すること', async () => {
    renderPanel({ body: '<p>本文</p>', body_truncated: true })

    expect(await screen.findByText(/続きは元の記事で読めます/)).toBeInTheDocument()
  })

  it.each(['javascript:alert(1)', 'data:text/html,a', null])(
    'URL が %j なら、元の記事へのリンクを出さないこと',
    async (url) => {
      renderPanel({ url })

      expect(await screen.findByRole('heading', { level: 1 })).toBeInTheDocument()
      expect(screen.queryByRole('link', { name: /元の記事を開く/ })).not.toBeInTheDocument()
    },
  )

  it('記事がなければ、存在しないページとして扱うこと', async () => {
    vi.spyOn(console, 'error').mockImplementation(() => undefined)
    stubApi(() => apiError('見つかりません', 404))
    renderWithRouter()

    expect(await screen.findByText('見つかりません')).toBeInTheDocument()
  })

  it.each([
    ['直接開いた記事', null, 0],
    ['新しいタブで開いた記事', { ctrlKey: true }, 0],
    ['同じタブの一覧から開いた記事', {}, 1],
  ])('%sの「戻る」は、前の画面があるときだけ履歴で戻ること', async (_, open, backs) => {
    stubApi(() => Response.json(articleDetail(1)))
    if (open !== null) {
      const { unmount } = render(
        <ArticleLink
          article={{
            ...article(1),
            publishedAt: null,
            postedAt: '',
            thumbnailUrl: null,
            socialCounts: [],
          }}
          onChange={() => {}}
        >
          記事を開く
        </ArticleLink>,
      )
      clickLink(screen.getByRole('link', { name: '記事を開く' }), open)
      unmount()
    }
    const router = renderWithRouter()
    await screen.findByRole('heading', { level: 1 })

    const link = screen.getByRole('link', { name: /戻る/ })
    clickLink(link)

    expect(link).toHaveAttribute('href', '/article')
    expect(router.back).toHaveBeenCalledTimes(backs)
  })

  function readArticle(id: number, attributes: Partial<EditionArticle> = {}): EditionArticle {
    return {
      ...article(id),
      publishedAt: null,
      postedAt: '2026-01-02T00:00:00.000Z',
      thumbnailUrl: null,
      socialCounts: [],
      ...attributes,
    } as EditionArticle
  }

  function openFromEdition(articles: EditionArticle[], name: string, init?: MouseEventInit) {
    const topics = articles.map((article) => ({
      id: article.id,
      section: 'main',
      headline: `見出し${article.id}`,
      summary: null,
      reason: null,
      articles: [article],
    }))
    const edition = { issuedOn: '2026-01-02', topics } as unknown as Edition
    const { unmount } = render(<EditionView edition={edition} onChange={() => {}} />)
    clickLink(screen.getByRole('link', { name }), init)
    unmount()
  }

  it('紙面から開いた記事の下に、まだ読んでいない次の話題を出すこと', async () => {
    stubApi(() => Response.json(articleDetail(1)))
    openFromEdition([readArticle(1), readArticle(11, { read: true }), readArticle(12)], '見出し1')
    renderWithRouter()

    const next = within(await screen.findByRole('region', { name: '次の話題' }))
    expect(next.getByRole('link', { name: '見出し12' })).toHaveAttribute('href', '/article/12')
    expect(next.queryByText('見出し11')).not.toBeInTheDocument()
  })

  it.each([
    ['最後の話題', [readArticle(11), readArticle(1)]],
    ['後の話題がすべて既読', [readArticle(1), readArticle(11, { read: true })]],
  ])('%sなら、次の話題を出さないこと', async (_, articles) => {
    stubApi(() => Response.json(articleDetail(1)))
    openFromEdition(articles, '見出し1')
    renderWithRouter()

    await screen.findByRole('heading', { level: 1 })
    expect(screen.queryByRole('region', { name: '次の話題' })).not.toBeInTheDocument()
  })

  it('紙面のあとに一覧から開いた記事には、次の話題を出さないこと', async () => {
    stubApi(() => Response.json(articleDetail(1)))
    openFromEdition([readArticle(1), readArticle(12)], '見出し1')
    const { unmount } = render(
      <ArticleLink article={readArticle(1)} onChange={() => {}}>
        一覧の記事
      </ArticleLink>,
    )
    clickLink(screen.getByRole('link', { name: '一覧の記事' }))
    unmount()
    renderWithRouter()

    await screen.findByRole('heading', { level: 1 })
    expect(screen.queryByRole('region', { name: '次の話題' })).not.toBeInTheDocument()
  })

  it('目次に、表示している本文の見出しを並べ、選んだ見出しへ移ること', async () => {
    const scrollIntoView = vi.fn()
    Element.prototype.scrollIntoView = scrollIntoView
    stubApi(
      () => Response.json(articleDetail(1, { body: '<h1>Section</h1><p>段落</p>' })),
      undefined,
      true,
    )
    renderWithRouter()
    const heading = await screen.findByRole('heading', { level: 2, name: '訳した節' })

    await userEvent.click(screen.getByRole('button', { name: '目次' }))
    expect(await screen.findAllByRole('menuitem')).toHaveLength(1)
    await userEvent.click(screen.getByRole('menuitem', { name: '訳した節' }))

    expect(scrollIntoView.mock.contexts).toEqual([heading])
    await waitFor(() => expect(screen.queryByRole('menu')).not.toBeInTheDocument())
    expect(heading).toHaveFocus()
  })

  it('折りたたんだ中の見出しを目次で選ぶと、開いて移ること', async () => {
    Element.prototype.scrollIntoView = vi.fn()
    renderPanel({
      body: '<details><summary>外</summary><details><summary>内</summary><h2>節</h2></details></details><details><summary>別</summary><p>段落</p></details>',
    })

    await userEvent.click(await screen.findByRole('button', { name: '目次' }))
    await userEvent.click(await screen.findByRole('menuitem', { name: '節' }))

    const isOpen = (name: string) => screen.getByText(name).closest('details')!.open
    expect([isOpen('外'), isOpen('内'), isOpen('別')]).toEqual([true, true, false])
    expect(screen.getByText('節')).toHaveFocus()
  })

  it('本文に見出しがなければ、目次を出さないこと', async () => {
    renderPanel({ body: '<p>段落</p>' })

    await screen.findByText('段落')
    expect(screen.queryByRole('button', { name: '目次' })).not.toBeInTheDocument()
  })

  it('読み込めなければ、そのことを表示すること', async () => {
    stubApi(() => apiError('失敗'))
    renderWithRouter()

    await waitFor(() => expect(screen.getByRole('alert')).toHaveTextContent('記事を読み込めません'))
  })
})
