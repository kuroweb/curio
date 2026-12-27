'use client'

import Link from 'next/link'
import { usePathname } from 'next/navigation'

import { ListIcon, SourceIcon, StatusIcon, TodayIcon } from '@/components/ui/icons'

const ITEMS = [
  { href: '/', label: '今日', Icon: TodayIcon },
  { href: '/article', label: 'すべての記事', Icon: ListIcon },
  { href: '/source', label: '情報源', Icon: SourceIcon },
  { href: '/status', label: '稼働状況', Icon: StatusIcon },
]

function currentState(pathname: string, href: string): 'page' | 'true' | undefined {
  if (pathname === href) return 'page'
  // 過去の紙面は、「今日」の中から開く。
  const section = `${pathname}/`.startsWith('/article/edition/')
    ? '/'
    : `/${pathname.split('/')[1]}`
  return section === href ? 'true' : undefined
}

export function Header() {
  const pathname = usePathname()

  return (
    <header className='border-b border-base-300 bg-base-100 sm:sticky sm:top-0 sm:z-10'>
      <a
        href='#main'
        className='btn btn-primary btn-sm sr-only focus:not-sr-only focus:absolute focus:top-2 focus:left-2 focus:z-20'
      >
        本文へ移動
      </a>
      <div className='mx-auto flex h-14 max-w-3xl items-center gap-6 px-4 sm:px-6'>
        <Link href='/' className='text-lg font-bold tracking-tight'>
          curio
        </Link>
        <nav
          aria-label='メイン'
          className='fixed inset-x-0 bottom-0 z-10 flex border-t border-base-300 bg-base-100 pb-[env(safe-area-inset-bottom)] sm:static sm:h-full sm:gap-1 sm:border-0 sm:pb-0'
        >
          {ITEMS.map(({ href, label, Icon }) => (
            <Link
              key={href}
              href={href}
              aria-current={currentState(pathname, href)}
              className='flex h-14 flex-1 flex-col items-center justify-center gap-0.5 border-t-2 border-transparent text-[0.6875rem] whitespace-nowrap text-base-content/75 -outline-offset-2 hover:text-base-content aria-[current]:border-primary aria-[current]:font-semibold aria-[current]:text-primary sm:h-full sm:flex-none sm:flex-row sm:border-b-2 sm:px-3 sm:text-sm sm:aria-[current]:border-t-transparent'
            >
              <span className='sm:hidden'>
                <Icon />
              </span>
              {label}
            </Link>
          ))}
        </nav>
      </div>
    </header>
  )
}
