import { screen, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { HTTPAccessFallbackBoundary } from 'next/dist/client/components/http-access-fallback/error-boundary'
import { describe, expect, it, vi } from 'vitest'

import { PastEditionPanel } from '@/features/article/components/PastEditionPanel'
import { formatDay } from '@/lib/format'
import { render } from '@/tests/render'

import { apiError, article, edition, topic } from '../articles'

function stubApi(respond: () => Response) {
  const fetchMock = vi.fn<typeof fetch>(async (_, init) =>
    init?.method === 'POST' ? Response.json({}) : respond(),
  )
  vi.stubGlobal('fetch', fetchMock)
  return fetchMock
}

describe('PastEditionPanel', () => {
  it('指定した日付の紙面を表示し、前後の紙面へ移れること', async () => {
    const fetchMock = stubApi(() =>
      Response.json(
        edition([topic(1, [article(1)])], {
          previous_issued_on: '2025-12-30',
          next_issued_on: '2026-01-05',
        }),
      ),
    )

    render(<PastEditionPanel date='2026-01-02' />)

    expect(await screen.findByRole('link', { name: /見出し1/ })).toBeInTheDocument()
    expect(
      screen.getByRole('heading', { name: `${formatDay('2026-01-02')}の紙面` }),
    ).toBeInTheDocument()
    for (const link of screen.getAllByRole('link', {
      name: `前の日（${formatDay('2025-12-30')}）の紙面へ`,
    })) {
      expect(link).toHaveAttribute('href', '/article/edition/2025-12-30')
    }
    for (const link of screen.getAllByRole('link', {
      name: `次の日（${formatDay('2026-01-05')}）の紙面へ`,
    })) {
      expect(link).toHaveAttribute('href', '/article/edition/2026-01-05')
    }
    expect(fetchMock.mock.calls[0][0]).toBe('/api/v1/article/editions/2026-01-02')
  })

  it('キーボードでボタンへ移ると、行き先の日付を表示すること', async () => {
    stubApi(() => Response.json(edition([], { previous_issued_on: '2025-12-30' })))
    render(<PastEditionPanel date='2026-01-02' />)
    await screen.findAllByRole('link', { name: /^前の日/ })

    await userEvent.tab()

    expect(
      await screen.findByText(formatDay('2025-12-30'), { selector: '[role=tooltip]' }),
    ).toBeInTheDocument()
  })

  it('既読にできること', async () => {
    stubApi(() => Response.json(edition([topic(1, [article(1)])])))
    render(<PastEditionPanel date='2026-01-02' />)

    await userEvent.click(await screen.findByRole('button', { name: '既読にする: 見出し1' }))

    expect(screen.getByRole('button', { name: '未読に戻す: 見出し1' })).toBeInTheDocument()
  })

  it('深掘りのある話題だけ、深掘りへ移れること', async () => {
    stubApi(() =>
      Response.json(
        edition([topic(1, [article(1)], { has_deep_dive: true }), topic(2, [article(2)])]),
      ),
    )
    render(<PastEditionPanel date='2026-01-02' />)

    const links = await screen.findAllByRole('link', { name: /深掘りを読む/ })

    expect(links).toHaveLength(1)
    expect(links[0]).toHaveAccessibleName('深掘りを読む: 見出し1')
    expect(links[0]).toHaveAttribute('href', '/article/edition/2026-01-02/topic/1')
  })

  it('話題がなければそのことを表示し、前後の紙面へは移れること', async () => {
    stubApi(() => Response.json(edition([], { previous_issued_on: '2025-12-30' })))

    render(<PastEditionPanel date='2026-01-02' />)

    expect(await screen.findByText('この日の話題はありません')).toBeInTheDocument()
    expect(screen.getAllByRole('link', { name: /^前の日/ })).toHaveLength(2)
  })

  it.each([
    {
      name: '前の紙面だけ',
      days: { previous_issued_on: '2025-12-30' },
      labels: [`前の日（${formatDay('2025-12-30')}）の紙面へ`, '次の日の紙面はありません'],
    },
    {
      name: '次の紙面だけ',
      days: { next_issued_on: '2026-01-05' },
      labels: ['前の日の紙面はありません', `次の日（${formatDay('2026-01-05')}）の紙面へ`],
    },
    {
      name: '前後の両方',
      days: { previous_issued_on: '2025-12-30', next_issued_on: '2026-01-05' },
      labels: [
        `前の日（${formatDay('2025-12-30')}）の紙面へ`,
        `次の日（${formatDay('2026-01-05')}）の紙面へ`,
      ],
    },
  ])(
    '$name があるとき、前へ、次への順にいつも2つ並べ、紙面のない側は押せないこと',
    async ({ days, labels }) => {
      stubApi(() => Response.json(edition([topic(1, [article(1)])], days)))

      render(<PastEditionPanel date='2026-01-02' />)

      const navigation = within(await screen.findByRole('navigation', { name: '前後の紙面' }))
      const controls = [
        ...navigation.queryAllByRole('link'),
        ...navigation.queryAllByRole('button'),
      ]
      expect(controls).toHaveLength(2)
      const [previous, next] = labels.map((name) => navigation.getByLabelText(name))
      expect(previous.compareDocumentPosition(next)).toBe(Node.DOCUMENT_POSITION_FOLLOWING)
      for (const control of [previous, next]) {
        if (control.getAttribute('aria-label')?.endsWith('ありません'))
          expect(control).toBeDisabled()
        else expect(control).toHaveAttribute('href')
      }
    },
  )

  it('紙面のない日付なら、存在しないページとして扱うこと', async () => {
    stubApi(() => apiError('見つかりません', 404))

    render(
      <HTTPAccessFallbackBoundary notFound={<p>存在しないページ</p>}>
        <PastEditionPanel date='2026-01-02' />
      </HTTPAccessFallbackBoundary>,
    )

    expect(await screen.findByText('存在しないページ')).toBeInTheDocument()
  })

  it('読み込めなければ、そのことを表示すること', async () => {
    stubApi(() => apiError('失敗'))

    render(<PastEditionPanel date='2026-01-02' />)

    expect(await screen.findByRole('alert')).toHaveTextContent('紙面を読み込めません')
  })
})
