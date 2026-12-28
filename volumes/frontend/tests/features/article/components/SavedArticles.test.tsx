import { screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'

import { SavedArticles } from '@/features/article/components/SavedArticles'
import { render } from '@/tests/render'

import { apiError, article } from '../articles'

function stubApi(...pages: (object | Response)[]) {
  const urls: string[] = []
  vi.stubGlobal(
    'fetch',
    vi.fn<typeof fetch>(async (input, init) => {
      if (init?.method) return new Response(null, { status: 204 })
      urls.push(String(input))
      const page = pages.shift() ?? { articles: [], next_cursor: null }
      return page instanceof Response ? page : Response.json(page)
    }),
  )
  return urls
}

describe('SavedArticles', () => {
  it('取っておいた記事を並べ、続きを読み込めること', async () => {
    const urls = stubApi(
      { articles: [article(1, { saved: true })], next_cursor: 'a_1' },
      { articles: [article(2, { saved: true })], next_cursor: null },
    )
    render(<SavedArticles />)

    await userEvent.click(await screen.findByRole('button', { name: '続きを読み込む' }))

    expect(await screen.findByRole('link', { name: /記事2/ })).toBeInTheDocument()
    expect(screen.getByRole('radiogroup', { name: '記事の見せ方' })).toBeInTheDocument()
    expect(urls).toEqual([
      '/api/v1/article/saved_articles',
      '/api/v1/article/saved_articles?cursor=a_1',
    ])
  })

  it('外した記事を一覧に残し、入れ直せること', async () => {
    stubApi({ articles: [article(1, { saved: true })], next_cursor: null })
    render(<SavedArticles />)

    await userEvent.click(
      await screen.findByRole('button', { name: '「あとで読む」から外す: 記事1' }),
    )
    await userEvent.click(await screen.findByRole('button', { name: 'あとで読む: 記事1' }))

    expect(
      await screen.findByRole('button', { name: '「あとで読む」から外す: 記事1' }),
    ).toBeInTheDocument()
  })

  it('1件もなければ、入れ方を示してすべての記事へ案内し、見せ方の切り替えを出さないこと', async () => {
    stubApi()

    render(<SavedArticles />)

    expect(await screen.findByText('あとで読む記事はありません')).toBeInTheDocument()
    expect(screen.getByRole('link', { name: 'すべての記事を見る' })).toHaveAttribute(
      'href',
      '/article',
    )
    expect(screen.getByText('記事のしおりの印を押すと、ここに並びます')).toBeInTheDocument()
    expect(screen.queryByRole('radiogroup', { name: '記事の見せ方' })).not.toBeInTheDocument()
  })

  it('読み込めなければ、そのことを表示すること', async () => {
    stubApi(apiError('失敗'))

    render(<SavedArticles />)

    expect(await screen.findByRole('alert')).toHaveTextContent('記事を読み込めません')
  })
})
