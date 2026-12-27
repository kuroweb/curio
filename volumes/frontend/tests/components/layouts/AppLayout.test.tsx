import { screen, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { beforeEach, describe, expect, it, vi } from 'vitest'

import { AppLayout } from '@/components/layouts/AppLayout'
import { render } from '@/tests/render'

const usePathname = vi.hoisted(() => vi.fn<() => string>())
vi.mock('next/navigation', () => ({ usePathname }))

beforeEach(() => usePathname.mockReturnValue('/'))

describe('AppLayout', () => {
  it.each([
    ['/', '今日', 'page'],
    ['/article', 'すべての記事', 'page'],
    ['/article/edition', '紙面一覧', 'page'],
    ['/article/edition/2026-01-02', '紙面一覧', 'true'],
    ['/source/new', '情報源', 'true'],
  ])('%s では、「%s」だけを現在地として示すこと', (pathname, label, current) => {
    usePathname.mockReturnValue(pathname)

    render(<AppLayout>本文</AppLayout>)

    const sidebar = screen.getByRole('navigation', { name: 'メイン' })
    expect(within(sidebar).getByRole('link', { name: label })).toHaveAttribute(
      'aria-current',
      current,
    )
    expect(sidebar.querySelectorAll('[aria-current]')).toHaveLength(1)
  })

  it('スマートフォンでは、情報源と稼働状況を「その他」から開けること', async () => {
    usePathname.mockReturnValue('/status')
    render(<AppLayout>本文</AppLayout>)
    // jsdom の画面の幅は1024pxなので、スマートフォンのナビゲーションは隠れている。
    const more = screen.getByRole('button', { name: 'その他', hidden: true })

    expect(more).toHaveAttribute('aria-current', 'true')
    await userEvent.click(more)

    expect(await screen.findByRole('menuitem', { name: '情報源', hidden: true })).toHaveAttribute(
      'href',
      '/source',
    )
    expect(screen.getByRole('menuitem', { name: '稼働状況', hidden: true })).toHaveAttribute(
      'aria-current',
      'page',
    )
  })
})
