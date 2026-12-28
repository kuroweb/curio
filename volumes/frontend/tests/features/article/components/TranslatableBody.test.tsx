import { act, screen, waitFor } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { afterEach, describe, expect, it, vi } from 'vitest'

import { TranslatableBody } from '@/features/article/components/TranslatableBody'
import { useTranslation } from '@/features/article/hooks/useTranslation'
import { render } from '@/tests/render'
import type { components } from '@/types/api-schema'

import { apiError } from '../articles'

type Translation = components['schemas']['Article.ArticleTranslation']

const TRANSLATED: Partial<Translation> = { status: 'succeeded', body: '<p>訳文</p>' }

function translation(attributes: Partial<Translation> = {}): Translation {
  return {
    available: true,
    status: null,
    error: null,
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

function Body() {
  return <TranslatableBody translation={useTranslation(7)} html='<p>original</p>' />
}

function renderBody() {
  return render(<Body />)
}

function returnToBody() {
  const names = ['translation-7', 'translation-7-language']
  window.history.replaceState({ curioReturn: { names, scrollY: 0, itemIndex: -1 } }, '')
  renderBody()
}

function renderUntranslated() {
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
  return {
    user: userEvent.setup({ advanceTimers: vi.advanceTimersByTime }),
    finish: () => {
      current = translation(TRANSLATED)
      return act(() => vi.advanceTimersByTimeAsync(3_000))
    },
  }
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

  it.each([
    ['原文', 'original'],
    ['日本語', '訳文'],
  ])('ブラウザの履歴で戻ると、%sで読んでいた続きから読めること', async (language, shown) => {
    stubApi(() => Response.json(translation(TRANSLATED)))
    const { unmount } = renderBody()
    await screen.findByText('訳文')
    await userEvent.click(screen.getByRole('radio', { name: '原文' }))
    await userEvent.click(screen.getByRole('radio', { name: language }))
    unmount()

    returnToBody()

    expect(screen.getByText(shown)).toBeInTheDocument()
  })

  it('まだ訳がなければ原文で開き、「日本語」を押すと頼み、訳し終えると日本語に替わること', async () => {
    const { user, finish } = renderUntranslated()

    expect(await screen.findByRole('radio', { name: '原文' })).toBeChecked()
    await user.click(screen.getByRole('radio', { name: '日本語' }))
    expect(await screen.findByText('翻訳中')).toBeInTheDocument()
    expect(screen.getByText('original')).toBeInTheDocument()

    await finish()
    expect(await screen.findByText('訳文')).toBeInTheDocument()
    expect(screen.getByRole('radio', { name: '日本語' })).toBeChecked()
  })

  it('待つ間に原文に戻していれば、訳し終えても原文のままにすること', async () => {
    const { user, finish } = renderUntranslated()

    await user.click(await screen.findByRole('radio', { name: '日本語' }))
    await screen.findByText('翻訳中')
    await user.click(screen.getByRole('radio', { name: '原文' }))
    await finish()

    await waitFor(() => expect(screen.queryByText('翻訳中')).not.toBeInTheDocument())
    expect(screen.getByText('original')).toBeInTheDocument()
  })

  it('原文を読み進めている間に訳し終えたら、原文のままにすること', async () => {
    const { user, finish } = renderUntranslated()

    await user.click(await screen.findByRole('radio', { name: '日本語' }))
    await screen.findByText('翻訳中')
    vi.spyOn(HTMLElement.prototype, 'getBoundingClientRect').mockReturnValue(
      new DOMRect(0, -500, 100, 40),
    )
    await finish()

    await waitFor(() => expect(screen.queryByText('翻訳中')).not.toBeInTheDocument())
    expect(screen.getByRole('radio', { name: '原文' })).toBeChecked()
    expect(screen.getByText('original')).toBeInTheDocument()
  })

  it('待つ間に画面を離れ、訳し終えたあとに履歴で戻っても、読み進めていた原文のままにすること', async () => {
    let current = translation({ status: 'running' })
    stubApi(() => Response.json(current))
    const { unmount } = renderBody()
    await screen.findByText('翻訳中')
    unmount()

    current = translation(TRANSLATED)
    vi.spyOn(HTMLElement.prototype, 'getBoundingClientRect').mockReturnValue(
      new DOMRect(0, -500, 100, 40),
    )
    returnToBody()

    await waitFor(() => expect(screen.queryByText('翻訳中')).not.toBeInTheDocument())
    expect(screen.getByText('original')).toBeInTheDocument()
  })

  it('失敗したら、原文と理由を表示し、「日本語」を押すともう一度頼むこと', async () => {
    let current = translation({ status: 'failed', error: '表の列が合いません' })
    stubApi(
      () => Response.json(current),
      () => {
        current = translation({ status: 'queued' })
        return Response.json(current, { status: 202 })
      },
    )
    renderBody()

    expect(await screen.findByRole('alert')).toHaveTextContent('表の列が合いません')
    expect(screen.getByRole('radio', { name: '原文' })).toBeChecked()

    await userEvent.click(screen.getByRole('radio', { name: '日本語' }))
    expect(await screen.findByText('順番待ち')).toBeInTheDocument()
    expect(screen.queryByRole('alert')).not.toBeInTheDocument()
  })

  it('頼めなければ、理由を表示し、原文に戻すこと', async () => {
    stubApi(
      () => Response.json(translation()),
      () => apiError('1日20回までです', 400),
    )
    renderBody()

    await userEvent.click(await screen.findByRole('radio', { name: '日本語' }))

    expect(await screen.findByRole('alert')).toHaveTextContent('1日20回までです')
    expect(screen.getByRole('radio', { name: '原文' })).toBeChecked()
  })

  it('日本語の記事では、原文だけを表示すること', async () => {
    const fetchMock = stubApi(() => Response.json(translation({ available: false })))
    renderBody()

    await vi.waitFor(() => expect(fetchMock).toHaveBeenCalled())

    expect(screen.getByText('original')).toBeInTheDocument()
    expect(screen.queryByRole('radio')).not.toBeInTheDocument()
  })

  it('訳の状況を読み込めなくても、原文を表示すること', async () => {
    stubApi(() => apiError('失敗'))
    renderBody()

    expect(await screen.findByRole('alert')).toHaveTextContent('日本語訳を読み込めません')
    expect(screen.getByText('original')).toBeInTheDocument()
  })

  it('訳の状況が分かるまで、切り替えの場所を空けておくこと', async () => {
    const { promise, resolve } = Promise.withResolvers<Response>()
    vi.stubGlobal(
      'fetch',
      vi.fn<typeof fetch>(() => promise),
    )
    renderBody()

    const tools = screen.getByText('original').closest('[data-article-body]')?.previousSibling
    expect(tools).toHaveAttribute('data-loading')

    resolve(Response.json(translation()))
    expect(await screen.findByRole('radio', { name: '日本語' })).toBeInTheDocument()
    expect(tools).not.toHaveAttribute('data-loading')
  })
})
