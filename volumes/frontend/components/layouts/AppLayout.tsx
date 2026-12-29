'use client'

import type { ReactNode } from 'react'

import {
  AppShell,
  AppShellFooter,
  AppShellMain,
  AppShellNavbar,
  Container,
  Divider,
  Kbd,
  Menu,
  NavLink,
  UnstyledButton,
} from '@mantine/core'
import Link from 'next/link'
import { usePathname } from 'next/navigation'

import {
  EditionIcon,
  EditionSettingIcon,
  FieldIcon,
  ListIcon,
  MoreIcon,
  SavedIcon,
  SearchIcon,
  SourceIcon,
  StatusIcon,
  TodayIcon,
} from '@/components/ui/icons'
import { ArticleSearchDialog } from '@/features/article/components/ArticleSearchDialog'
import { useArticleSearch } from '@/features/article/hooks/useArticleSearch'
import { findOrigin } from '@/lib/returnPosition'

import classes from './AppLayout.module.css'
import { ColorSchemeControl } from './ColorSchemeControl'
import { ColorSchemeMenuItems } from './ColorSchemeMenuItems'

const READING_ITEMS = [
  { href: '/', label: '今日', Icon: TodayIcon },
  { href: '/article/edition', label: '紙面一覧', Icon: EditionIcon },
  { href: '/article', label: 'すべての記事', Icon: ListIcon },
  { href: '/article/saved', label: 'あとで読む', Icon: SavedIcon },
]
const MANAGEMENT_ITEMS = [
  { href: '/source', label: '情報源', Icon: SourceIcon },
  { href: '/article/field', label: '記事の分野', Icon: FieldIcon },
  { href: '/article/edition-setting', label: '紙面の設定', Icon: EditionSettingIcon },
  { href: '/status', label: '稼働状況', Icon: StatusIcon },
]

function findCurrentHref(pathname: string): string | undefined {
  return [...READING_ITEMS, ...MANAGEMENT_ITEMS]
    .map(({ href }) => href)
    .filter((href) => pathname === href || pathname.startsWith(`${href}/`))
    .sort((a, b) => b.length - a.length)[0]
}

export function AppLayout({ children }: { children: ReactNode }) {
  const pathname = usePathname()
  const currentHref = findCurrentHref(findOrigin(pathname) ?? pathname)
  const search = useArticleSearch()
  const currentState = (href: string) => {
    if (href !== currentHref) return undefined
    return href === pathname ? 'page' : 'true'
  }

  const sidebarLinks = (items: typeof READING_ITEMS) =>
    items.map(({ href, label, Icon }) => (
      <NavLink
        key={href}
        component={Link}
        href={href}
        label={label}
        leftSection={<Icon />}
        active={href === currentHref}
        aria-current={currentState(href)}
        className={classes.sidebarLink}
      />
    ))

  return (
    <AppShell
      navbar={{ width: 216, breakpoint: 'md', collapsed: { mobile: true } }}
      // セーフエリアの余白は、AppShell がこの高さと本文の下の余白に足す。
      footer={{ height: { base: 56, md: 0 } }}
      padding={{ base: 'md', sm: 'lg', md: 'xl' }}
    >
      <a href='#main' className={classes.skipLink}>
        本文へ移動
      </a>
      <AppShellNavbar aria-label='メイン' visibleFrom='md' p='sm'>
        <Link href='/' className={classes.brand}>
          curio
        </Link>
        <NavLink
          component='button'
          type='button'
          label='検索'
          leftSection={<SearchIcon />}
          rightSection={<Kbd aria-hidden='true'>/</Kbd>}
          aria-keyshortcuts='/'
          onClick={search.open}
          className={classes.sidebarLink}
        />
        {sidebarLinks(READING_ITEMS)}
        <Divider my='sm' />
        {sidebarLinks(MANAGEMENT_ITEMS)}
        <ColorSchemeControl />
      </AppShellNavbar>
      <AppShellFooter hiddenFrom='md'>
        <nav aria-label='メイン' className={classes.tabs}>
          {READING_ITEMS.map(({ href, label, Icon }) => (
            <Link key={href} href={href} aria-current={currentState(href)} className={classes.tab}>
              <Icon />
              {label}
            </Link>
          ))}
          <UnstyledButton onClick={search.open} className={classes.tab}>
            <SearchIcon />
            検索
          </UnstyledButton>
          <Menu position='top-end' width={240}>
            <Menu.Target>
              <UnstyledButton
                className={classes.tab}
                aria-current={
                  MANAGEMENT_ITEMS.some(({ href }) => href === currentHref) ? 'true' : undefined
                }
              >
                <MoreIcon />
                その他
              </UnstyledButton>
            </Menu.Target>
            <Menu.Dropdown>
              {MANAGEMENT_ITEMS.map(({ href, label, Icon }) => (
                <Menu.Item
                  key={href}
                  component={Link}
                  href={href}
                  leftSection={<Icon />}
                  aria-current={currentState(href)}
                  className={classes.menuItem}
                >
                  {label}
                </Menu.Item>
              ))}
              <Menu.Divider />
              <ColorSchemeMenuItems />
            </Menu.Dropdown>
          </Menu>
        </nav>
      </AppShellFooter>
      <AppShellMain id='main' tabIndex={-1} className={classes.main}>
        <Container size={1080} p={0}>
          {children}
        </Container>
      </AppShellMain>
      <ArticleSearchDialog opened={search.opened} onClose={search.close} />
    </AppShell>
  )
}
