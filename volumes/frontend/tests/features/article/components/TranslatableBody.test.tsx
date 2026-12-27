import { act, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { afterEach, describe, expect, it, vi } from 'vitest'

import { TranslatableBody } from '@/features/article/components/TranslatableBody'
import { render } from '@/tests/render'
import type { components } from '@/types/api-schema'

import { apiError } from '../articles'

type Translation = components['schemas']['Article.ArticleTranslation']

const TRANSLATED: Partial<Translation> = { status: 'succeeded', body: '訳文' }

function translation(attributes: Partial<Translation> = {}): Translation {
  return {
    available: true,
    status: null,
    error: null,
    remaining_count: 20,
    body: null,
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

function renderBody() {
  render(
    <TranslatableBody articleId={7} text='original'>
      {(text) => <p>{text}</p>}
    </TranslatableBody>,
  )
}

describe('TranslatableBody', () => {
  afterEach(() => {
    vi.useRealTimers()
    vi.restoreAllMocks()
  })

  it('訳があれば日本語で表示し、原文と切り替えられること', async () => {
    stubApi(() => Response.json(translation(TRANSLATED)))
    renderBody()

    expect(await screen.findByText('訳文')).toBeInTheDocument()
    await userEvent.click(screen.getByRole('radio', { name: '原文' }))
    expect(screen.getByText('original')).toBeInTheDocument()
    expect(screen.queryByText('訳文')).not.toBeInTheDocument()

    await userEvent.click(screen.getByRole('radio', { name: '日本語' }))
    expect(screen.getByText('訳文')).toBeInTheDocument()
  })

  it('頼んでから訳し終えるまで原文を表示し、終わると日本語に切り替えること', async () => {
    vi.useFakeTimers({ shouldAdvanceTime: true })
    let current = translation()
    stubApi(
      () => Response.json(current),
      () => {
        current = translation({ status: 'running' })
        return Response.json(current, { status: 202 })
      },
    )
    renderBody()
    const user = userEvent.setup({ advanceTimers: vi.advanceTimersByTime })

    await user.click(await screen.findByRole('button', { name: '日本語で読む' }))
    expect(await screen.findByText('翻訳中')).toBeInTheDocument()
    expect(screen.getByText('original')).toBeInTheDocument()

    current = translation(TRANSLATED)
    await act(() => vi.advanceTimersByTimeAsync(3_000))
    expect(await screen.findByText('訳文')).toBeInTheDocument()
  })

  it('原文を読み進めている間に訳し終えたら、原文のままにすること', async () => {
    vi.spyOn(HTMLElement.prototype, 'getBoundingClientRect').mockReturnValue(
      new DOMRect(0, -500, 100, 40),
    )
    stubApi(() => Response.json(translation(TRANSLATED)))
    renderBody()

    expect(await screen.findByRole('radio', { name: '原文' })).toBeChecked()
    expect(screen.getByText('original')).toBeInTheDocument()
  })

  it('失敗したら、原文と理由を表示し、もう一度頼めること', async () => {
    stubApi(() => Response.json(translation({ status: 'failed', error: '表の列が合いません' })))
    renderBody()

    expect(await screen.findByRole('alert')).toHaveTextContent('表の列が合いません')
    expect(screen.getByText('original')).toBeInTheDocument()
    expect(screen.getByRole('button', { name: 'もう一度作る' })).toBeEnabled()
  })

  it('日本語の記事では、原文だけを表示すること', async () => {
    const fetchMock = stubApi(() => Response.json(translation({ available: false })))
    renderBody()

    await vi.waitFor(() => expect(fetchMock).toHaveBeenCalled())

    expect(screen.getByText('original')).toBeInTheDocument()
    expect(screen.queryByRole('button')).not.toBeInTheDocument()
  })

  it('訳の状況を読み込めなくても、原文を表示すること', async () => {
    stubApi(() => apiError('失敗'))
    renderBody()

    expect(await screen.findByRole('alert')).toHaveTextContent('日本語訳を読み込めません')
    expect(screen.getByText('original')).toBeInTheDocument()
  })
})
