import { screen, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'

import { DetailedDigest } from '@/features/article/components/DetailedDigest'
import { render } from '@/tests/render'
import type { components } from '@/types/api-schema'

import { apiError } from '../articles'

type Digest = components['schemas']['Article.ArticleDetailedDigest']

function digest(attributes: Partial<Digest> = {}): Digest {
  return {
    available: true,
    status: null,
    error: null,
    points: [],
    novelty: null,
    terms: [],
    ...attributes,
  }
}

function stubApi(respond: () => Response, request: () => Response = respond) {
  const fetchMock = vi.fn<typeof fetch>(async (_, init) =>
    init?.method === 'POST' ? request() : respond(),
  )
  vi.stubGlobal('fetch', fetchMock)
  return fetchMock
}

async function openDigest() {
  const view = render(<DetailedDigest articleId={7} />)
  await userEvent.click(await screen.findByRole('button', { name: '詳しい要点' }))
  return view
}

describe('DetailedDigest', () => {
  it('押すまで何も頼まず、押すと頼んで順番待ちを表示すること', async () => {
    let current = digest()
    const fetchMock = stubApi(
      () => Response.json(current),
      () => {
        current = digest({ status: 'queued' })
        return Response.json(current, { status: 202 })
      },
    )
    render(<DetailedDigest articleId={7} />)

    const button = await screen.findByRole('button', { name: '詳しい要点' })
    const requests = () => fetchMock.mock.calls.filter(([, init]) => init?.method === 'POST')
    expect(requests()).toHaveLength(0)
    await userEvent.click(button)

    expect(await screen.findByText('順番待ち')).toBeInTheDocument()
    expect(requests()).toHaveLength(1)
    expect(requests()[0][0]).toBe('/api/v1/article/articles/7/detailed_digest')
  })

  it('書いてあること、新しいこと、言葉の補足を、文字として表示すること', async () => {
    const html = '<img src=x onerror=alert(1)>'
    stubApi(() =>
      Response.json(
        digest({
          status: 'succeeded',
          points: ['要点1', html, '要点3'],
          novelty: '新しい点',
          terms: [{ term: 'TLS', description: '通信を暗号化する仕組み' }],
        }),
      ),
    )
    await openDigest()

    const section = within(await screen.findByRole('region', { name: '詳しい要点' }))

    expect(section.getAllByRole('listitem').map((item) => item.textContent)).toEqual([
      '要点1',
      html,
      '要点3',
    ])
    expect(section.getByRole('heading', { name: '何が新しいか' })).toBeInTheDocument()
    expect(section.getByText('新しい点')).toBeInTheDocument()
    expect(section.getByRole('term')).toHaveTextContent('TLS')
    expect(section.queryByRole('button')).not.toBeInTheDocument()
  })

  it('新しいことと言葉の補足がなければ、見出しごと出さないこと', async () => {
    stubApi(() => Response.json(digest({ status: 'succeeded', points: ['a', 'b', 'c'] })))
    await openDigest()

    expect(await screen.findByText('a')).toBeInTheDocument()
    expect(screen.queryByRole('heading')).not.toBeInTheDocument()
  })

  it('失敗したら理由を表示し、もう一度頼めること', async () => {
    let current = digest({ status: 'failed', error: '時間内に終わりませんでした' })
    stubApi(
      () => Response.json(current),
      () => {
        current = digest({ status: 'running' })
        return Response.json(current, { status: 202 })
      },
    )
    await openDigest()

    expect(await screen.findByRole('alert')).toHaveTextContent('時間内に終わりませんでした')
    await userEvent.click(screen.getByRole('button', { name: 'もう一度作る' }))

    expect(await screen.findByText('作成中')).toBeInTheDocument()
  })

  it('頼めなければ、理由を表示すること', async () => {
    stubApi(
      () => Response.json(digest()),
      () => apiError('1日30回までです', 400),
    )
    await openDigest()

    expect(await screen.findByRole('alert')).toHaveTextContent('1日30回までです')
    expect(screen.getByRole('button', { name: 'もう一度作る' })).toBeInTheDocument()
  })

  it('書き終えていても閉じて開き、押すたびに開閉し、頼み直さないこと', async () => {
    const fetchMock = stubApi(() =>
      Response.json(digest({ status: 'succeeded', points: ['a', 'b', 'c'] })),
    )
    render(<DetailedDigest articleId={7} />)
    const button = await screen.findByRole('button', { name: '詳しい要点', expanded: false })
    expect(screen.queryByText('a')).not.toBeInTheDocument()

    await userEvent.click(button)
    expect(screen.getByText('a')).toBeInTheDocument()
    await userEvent.click(button)
    expect(screen.queryByText('a')).not.toBeInTheDocument()
    expect(fetchMock.mock.calls.some(([, init]) => init?.method === 'POST')).toBe(false)
  })

  it('ブラウザの履歴で戻ると、開いていた詳しい要点を開いたままにすること', async () => {
    stubApi(() => Response.json(digest({ status: 'succeeded', points: ['a', 'b', 'c'] })))
    const { unmount } = await openDigest()
    unmount()

    const names = ['detailed-digest-7', 'detailed-digest-7-opened']
    window.history.replaceState({ curioReturn: { names, scrollY: 0, itemIndex: -1 } }, '')
    render(<DetailedDigest articleId={7} />)

    expect(screen.getByText('a')).toBeInTheDocument()
  })

  it('状況が分かるまで、ボタンの場所に読み込み中の印を出すこと', async () => {
    const { promise, resolve } = Promise.withResolvers<Response>()
    vi.stubGlobal(
      'fetch',
      vi.fn<typeof fetch>(() => promise),
    )
    const { container } = render(<DetailedDigest articleId={7} />)

    expect(container.querySelector('.mantine-Skeleton-root')).toBeInTheDocument()

    resolve(Response.json(digest()))
    expect(await screen.findByRole('button', { name: '詳しい要点' })).toBeInTheDocument()
    expect(container.querySelector('.mantine-Skeleton-root')).not.toBeInTheDocument()
  })

  it('作れない記事では、何も表示しないこと', async () => {
    const fetchMock = stubApi(() => Response.json(digest({ available: false })))
    render(<DetailedDigest articleId={7} />)

    await vi.waitFor(() => expect(fetchMock).toHaveBeenCalled())

    expect(screen.queryByRole('button')).not.toBeInTheDocument()
  })

  it('読み込めなければ、そのことを表示すること', async () => {
    stubApi(() => apiError('失敗'))
    render(<DetailedDigest articleId={7} />)

    expect(await screen.findByRole('alert')).toHaveTextContent('詳しい要点を読み込めません')
  })
})
