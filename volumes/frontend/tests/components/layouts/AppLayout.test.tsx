import { screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { beforeEach, describe, expect, it, vi } from 'vitest'

import { AppLayout } from '@/components/layouts/AppLayout'
import { ThemeProvider } from '@/components/layouts/ThemeProvider'
import { ArticleSearch } from '@/features/article/components/ArticleSearch'
import { recordOpenedPath } from '@/lib/returnPosition'
import { render } from '@/tests/render'

const usePathname = vi.hoisted(() => vi.fn<() => string>())
const push = vi.hoisted(() => vi.fn<(path: string) => void>())
vi.mock('next/navigation', () => ({ usePathname, useRouter: () => ({ push }) }))

beforeEach(() => {
  localStorage.clear()
  push.mockClear()
  usePathname.mockReturnValue('/')
})

// jsdom の画面の幅は1024pxなので、スマートフォンのナビゲーションは隠れている。
async function openSearchFromMenu() {
  await userEvent.click(screen.getByRole('button', { name: 'その他', hidden: true }))
  await userEvent.click(await screen.findByRole('menuitem', { name: '検索', hidden: true }))
}

describe('AppLayout', () => {
  it.each([
    ['/', '今日', 'page'],
    ['/article', 'すべての記事', 'page'],
    ['/article/edition', '紙面一覧', 'page'],
    ['/article/edition/2026-01-02', '紙面一覧', 'true'],
    ['/article/edition-setting', '紙面の設定', 'page'],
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

  it.each([
    ['/', 'page'],
    ['/article/edition', 'true'],
    ['/article/edition/2026-01-02', 'true'],
  ])('%s では、スマートフォンの「紙面」を現在地として示すこと', (pathname, current) => {
    usePathname.mockReturnValue(pathname)

    render(<AppLayout>本文</AppLayout>)

    const tab = screen.getByRole('link', { name: '紙面', hidden: true })
    expect(tab).toHaveAttribute('href', '/')
    expect(tab).toHaveAttribute('aria-current', current)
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

  it.each([
    ['サイドバー', () => userEvent.click(screen.getByRole('button', { name: '検索' }))],
    ['スマートフォンの「その他」', openSearchFromMenu],
  ])(
    '%sの「検索」から言葉を入れると、「すべての記事」の検索の結果へ移ること',
    async (_, openSearch) => {
      render(<AppLayout>本文</AppLayout>)

      await openSearch()
      const field = await screen.findByRole('searchbox', { name: '検索' })
      await waitFor(() => expect(field).toHaveFocus())
      await userEvent.type(field, ' C++ & 検索 {Enter}')

      expect(push).toHaveBeenCalledExactlyOnceWith(
        `/article?${new URLSearchParams({ query: 'C++ & 検索' })}`,
      )
      await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())
    },
  )

  it('/ で検索を開き、言葉を入れなければ移らず、Esc で閉じること', async () => {
    render(<AppLayout>本文</AppLayout>)

    await userEvent.keyboard('/')
    const field = await screen.findByRole('searchbox', { name: '検索' })
    await waitFor(() => expect(field).toHaveFocus())
    expect(field).toHaveValue('')
    await userEvent.keyboard(' {Enter}')

    expect(push).not.toHaveBeenCalled()
    expect(field).toBeInTheDocument()
    await userEvent.keyboard('{Escape}')
    await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())
  })

  it('画面に検索の欄があれば、「検索」でも / でも、その欄へ移ること', async () => {
    render(
      <AppLayout>
        <ArticleSearch query='' onSearch={() => undefined} />
      </AppLayout>,
    )
    const field = screen.getByRole('searchbox', { name: '検索' })

    await userEvent.keyboard('/')
    expect(field).toHaveFocus()
    expect(field).toHaveValue('')
    field.blur()
    await userEvent.click(
      within(screen.getByRole('navigation', { name: 'メイン' })).getByRole('button', {
        name: '検索',
      }),
    )
    expect(field).toHaveFocus()
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
  })

  it('画面に検索の欄があれば、「その他」の「検索」でも、メニューを閉じてその欄へ移ること', async () => {
    render(
      <AppLayout>
        <ArticleSearch query='' onSearch={() => undefined} />
      </AppLayout>,
    )
    // 隠れたボタンにはフォーカスが移らないので、画面の幅で隠すスタイルを外す。
    document.querySelector('style[data-mantine-styles=classes]')?.replaceChildren()

    await openSearchFromMenu()
    // メニューは、閉じて少したってからフォーカスを戻す。
    await new Promise((resolve) => setTimeout(resolve, 50))

    expect(screen.queryByRole('menuitem', { name: '検索', hidden: true })).not.toBeInTheDocument()
    expect(screen.getByRole('searchbox', { name: '検索' })).toHaveFocus()
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
  })

  it('画面の検索の欄が隠れていれば、検索を開くこと', async () => {
    render(
      <AppLayout>
        <ArticleSearch query='' onSearch={() => undefined} />
      </AppLayout>,
    )
    // jsdom は、隠れている要素にもフォーカスを移す。
    vi.spyOn(screen.getByRole('searchbox', { name: '検索' }), 'focus').mockReturnValue()

    await userEvent.keyboard('/')

    expect(await screen.findByRole('dialog', { name: 'すべての記事を検索' })).toBeInTheDocument()
  })

  it('文字の入力中は、/ が文字として入ること', async () => {
    render(
      <AppLayout>
        <input aria-label='名前' />
      </AppLayout>,
    )

    await userEvent.type(screen.getByRole('textbox', { name: '名前' }), 'a/b')

    expect(screen.getByRole('textbox', { name: '名前' })).toHaveValue('a/b')
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
  })

  it('検索を開いたまま別の画面へ移ると、閉じること', async () => {
    const { rerender } = render(<AppLayout>本文</AppLayout>)
    await userEvent.keyboard('/')
    await screen.findByRole('dialog')

    usePathname.mockReturnValue('/status')
    rerender(<AppLayout>本文</AppLayout>)

    await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())
  })

  it('スマートフォンでは、情報源、記事の分野、紙面の設定、稼働状況を「その他」から開けること', async () => {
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
    expect(screen.getByRole('menuitem', { name: '記事の分野', hidden: true })).toHaveAttribute(
      'href',
      '/article/field',
    )
    expect(screen.getByRole('menuitem', { name: '紙面の設定', hidden: true })).toHaveAttribute(
      'href',
      '/article/edition-setting',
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
