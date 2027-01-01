import { screen } from '@testing-library/react'
import { afterEach, describe, expect, it, vi } from 'vitest'

import type { Article } from '@/features/article/api/types'
import { ArticleOrigin } from '@/features/article/components/ArticleOrigin'
import { render } from '@/tests/render'

function renderOrigin(socialCounts: Article['socialCounts']) {
  const article = {
    postedAt: '2026-01-02T00:00:00.000Z',
    publishedAt: '2026-01-02T00:00:00.000Z',
    sources: [{ id: 1, name: 'Ruby' }],
    socialCounts,
  } as Article
  render(<ArticleOrigin article={article} />)
}

describe('ArticleOrigin', () => {
  afterEach(() => {
    vi.useRealTimers()
  })

  it('相手のサービスで付いた数を、種類ごとに、どのサービスの数かが分かる形で出すこと', () => {
    renderOrigin([
      { kind: 'zenn_like', count: 1234 },
      { kind: 'qiita_like', count: 5 },
      { kind: 'hatena_bookmark', count: 45 },
      { kind: 'hacker_news_point', count: 300 },
    ])

    expect(screen.getByTitle('Zennのいいね')).toHaveTextContent('Zenn1,234')
    expect(screen.getByTitle('Qiitaのいいね')).toHaveTextContent('Qiita5')
    expect(screen.getByTitle('はてなブックマーク')).toHaveTextContent('はてブ45')
    expect(screen.getByTitle('Hacker Newsのポイント')).toHaveTextContent('HN300')
  })

  it.each([[[]], [[{ kind: 'zenn_like' as const, count: 0 }]]])(
    '数が %j の記事には、数もサービスの名前も出さないこと',
    (socialCounts) => {
      vi.useFakeTimers({ now: new Date('2026-06-01T00:00:00Z') })
      renderOrigin(socialCounts)

      expect(screen.getByText('1月2日')).toBeInTheDocument()
      expect(screen.queryByTitle('Zennのいいね')).not.toBeInTheDocument()
    },
  )
})
