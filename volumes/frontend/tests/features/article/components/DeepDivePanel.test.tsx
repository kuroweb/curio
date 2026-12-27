import { screen, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { HTTPAccessFallbackBoundary } from 'next/dist/client/components/http-access-fallback/error-boundary'
import { describe, expect, it, vi } from 'vitest'

import { DeepDivePanel } from '@/features/article/components/DeepDivePanel'
import { formatDay } from '@/lib/format'
import { render } from '@/tests/render'

import { apiError, article, deepDive, topic } from '../articles'

function stubApi(respond: () => Response, react: () => Response = () => Response.json({})) {
  const fetchMock = vi.fn<typeof fetch>(async (_, init) =>
    init?.method === 'POST' ? react() : respond(),
  )
  vi.stubGlobal('fetch', fetchMock)
  return fetchMock
}

const pair = topic(1, [article(1), article(2)])

describe('DeepDivePanel', () => {
  it('見出し、要約、書かれている項目だけを表示し、紙面へ戻れること', async () => {
    const fetchMock = stubApi(() =>
      Response.json(deepDive(pair, { what_changes: [{ text: '変わること', article_ids: [2] }] })),
    )

    render(<DeepDivePanel date='2026-01-02' topicId='1' />)

    expect(await screen.findByRole('heading', { level: 1, name: '見出し1' })).toBeInTheDocument()
    expect(screen.getByText('要約1')).toBeInTheDocument()
    expect(
      within(screen.getByRole('region', { name: '何が変わるか' })).getByText('変わること'),
    ).toBeInTheDocument()
    expect(screen.queryByRole('region', { name: '誰に関係するか' })).not.toBeInTheDocument()
    expect(screen.queryByRole('region', { name: '記事ごとの違い' })).not.toBeInTheDocument()
    expect(screen.getByRole('link', { name: `${formatDay('2026-01-02')}の紙面` })).toHaveAttribute(
      'href',
      '/article/edition/2026-01-02',
    )
    expect(fetchMock.mock.calls[0][0]).toBe(
      '/api/v1/article/editions/2026-01-02/topics/1/deep_dive',
    )
  })

  it('段落の番号から、もとになった記事を開いて既読にすること', async () => {
    const fetchMock = stubApi(() =>
      Response.json(deepDive(pair, { what_happened: [{ text: '起きたこと', article_ids: [2] }] })),
    )
    render(<DeepDivePanel date='2026-01-02' topicId='1' />)

    const section = within(await screen.findByRole('region', { name: '何が起きたか' }))
    const link = section.getByRole('link')
    expect(link).toHaveAccessibleName(/^2\s?: 記事2/)
    expect(link).toHaveAttribute('href', 'https://example.com/2')
    await userEvent.click(link)

    expect(screen.getByRole('button', { name: '未読に戻す: 記事2' })).toBeInTheDocument()
    expect(screen.getByRole('button', { name: '既読にする: 記事1' })).toBeInTheDocument()
    const [path, init] = fetchMock.mock.calls.find(([, init]) => init?.method === 'POST')!
    expect(path).toBe('/api/v1/feedback/reactions')
    expect(JSON.parse(init?.body as string)).toEqual({ article_id: 2, kind: 'opened' })
  })

  it('記事ごとの違いを、記事の題名と、その記事へのリンクとともに表示すること', async () => {
    stubApi(() =>
      Response.json(deepDive(pair, { differences: [{ article_id: 2, text: '数字がある' }] })),
    )
    render(<DeepDivePanel date='2026-01-02' topicId='1' />)

    const section = within(await screen.findByRole('region', { name: '記事ごとの違い' }))

    expect(section.getByRole('heading', { name: '記事2' })).toBeInTheDocument()
    expect(section.getByText('数字がある')).toBeInTheDocument()
    expect(section.getByRole('link')).toHaveAttribute('href', 'https://example.com/2')
    expect(section.queryByText('記事1')).not.toBeInTheDocument()
  })

  it('記事ごとの違いと番号の題名も、日本語に訳した題名で出すこと', async () => {
    const translated = article(2, {
      title: 'Ruby Released',
      digest: { title: 'Ruby リリース', summary: null },
    })
    stubApi(() =>
      Response.json(
        deepDive(topic(1, [article(1), translated]), {
          differences: [{ article_id: 2, text: '数字がある' }],
        }),
      ),
    )
    render(<DeepDivePanel date='2026-01-02' topicId='1' />)

    const section = within(await screen.findByRole('region', { name: '記事ごとの違い' }))

    expect(section.getByRole('heading', { name: 'Ruby リリース' })).toBeInTheDocument()
    expect(section.getByRole('link', { name: /Ruby リリース/ })).toBeInTheDocument()
  })

  it('記事が1つなら、段落に番号を出さず、元の記事を表示すること', async () => {
    stubApi(() => Response.json(deepDive(topic(1, [article(1)]))))
    render(<DeepDivePanel date='2026-01-02' topicId='1' />)

    const section = within(await screen.findByRole('region', { name: '何が起きたか' }))

    expect(section.queryByRole('link')).not.toBeInTheDocument()
    expect(
      within(screen.getByRole('list', { name: '元の記事' })).getByRole('link', { name: /記事1/ }),
    ).toHaveAttribute('href', 'https://example.com/1')
  })

  it('既読を保存できなければ、未読に戻して理由を表示すること', async () => {
    stubApi(
      () => Response.json(deepDive(topic(1, [article(1)]))),
      () => apiError('見つかりません', 404),
    )
    render(<DeepDivePanel date='2026-01-02' topicId='1' />)

    await userEvent.click(await screen.findByRole('button', { name: '既読にする: 記事1' }))

    expect(await screen.findByRole('alert')).toHaveTextContent('見つかりません')
    expect(screen.getByRole('button', { name: '既読にする: 記事1' })).toBeInTheDocument()
  })

  it('LLM の文に HTML があっても、文字として表示すること', async () => {
    const text = '<img src=x onerror=alert(1)>'
    stubApi(() =>
      Response.json(
        deepDive(topic(1, [article(1)]), { what_happened: [{ text, article_ids: [1] }] }),
      ),
    )

    render(<DeepDivePanel date='2026-01-02' topicId='1' />)

    expect(await screen.findByText(text)).toBeInTheDocument()
  })

  it('深掘りがなければ、存在しないページとして扱うこと', async () => {
    stubApi(() => apiError('見つかりません', 404))

    render(
      <HTTPAccessFallbackBoundary notFound={<p>存在しないページ</p>}>
        <DeepDivePanel date='2026-01-02' topicId='1' />
      </HTTPAccessFallbackBoundary>,
    )

    expect(await screen.findByText('存在しないページ')).toBeInTheDocument()
  })

  it('読み込めなければ、そのことを表示すること', async () => {
    stubApi(() => apiError('失敗'))

    render(<DeepDivePanel date='2026-01-02' topicId='1' />)

    expect(await screen.findByRole('alert')).toHaveTextContent('話題を読み込めません')
  })
})
