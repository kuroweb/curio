import { screen, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { beforeEach, describe, expect, it, vi } from 'vitest'

import { AppLayout } from '@/components/layouts/AppLayout'
import { ThemeProvider } from '@/components/layouts/ThemeProvider'
import { recordOpenedPath } from '@/lib/returnPosition'
import { render } from '@/tests/render'

const usePathname = vi.hoisted(() => vi.fn<() => string>())
vi.mock('next/navigation', () => ({ usePathname }))

beforeEach(() => {
  localStorage.clear()
  usePathname.mockReturnValue('/')
})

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

  it('記事の画面では、開いた元の画面を現在地として示し、記事から記事へ進んでも変えないこと', () => {
    recordOpenedPath('/article/1')
    window.history.replaceState(null, '', '/article/1')
    recordOpenedPath('/article/2')
    window.history.replaceState(null, '', '/')
    usePathname.mockReturnValue('/article/2')

    render(<AppLayout>本文</AppLayout>)

    const sidebar = screen.getByRole('navigation', { name: 'メイン' })
    expect(within(sidebar).getByRole('link', { name: '今日' })).toHaveAttribute(
      'aria-current',
      'true',
    )
    expect(sidebar.querySelectorAll('[aria-current]')).toHaveLength(1)
  })

  it('直接開いた記事の画面では、「すべての記事」を現在地として示すこと', () => {
    usePathname.mockReturnValue('/article/3')

    render(<AppLayout>本文</AppLayout>)

    const sidebar = screen.getByRole('navigation', { name: 'メイン' })
    expect(within(sidebar).getByRole('link', { name: 'すべての記事' })).toHaveAttribute(
      'aria-current',
      'true',
    )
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

  it('スマートフォンでは、「その他」から配色を選べて、選んだ値が分かること', async () => {
    render(<AppLayout>本文</AppLayout>, { wrapper: ThemeProvider })
    const more = screen.getByRole('button', { name: 'その他', hidden: true })

    await userEvent.click(more)
    const group = await screen.findByRole('group', { name: '配色', hidden: true })
    expect(
      within(group).getByRole('menuitemradio', { name: '端末の設定に合わせる', hidden: true }),
    ).toBeChecked()
    await userEvent.click(
      within(group).getByRole('menuitemradio', { name: 'ダーク', hidden: true }),
    )

    expect(document.documentElement).toHaveAttribute('data-mantine-color-scheme', 'dark')
    await userEvent.click(more)
    expect(await screen.findByRole('menuitemradio', { name: 'ダーク', hidden: true })).toBeChecked()
  })
})
