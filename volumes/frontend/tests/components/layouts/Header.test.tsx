import { render, screen } from '@testing-library/react'
import { describe, expect, it, vi } from 'vitest'

import { Header } from '@/components/layouts/Header'

const usePathname = vi.hoisted(() => vi.fn<() => string>())
vi.mock('next/navigation', () => ({ usePathname }))

describe('Header', () => {
  it.each([
    ['/', '今日', 'page'],
    ['/article', 'すべての記事', 'page'],
    ['/article/edition', '今日', 'true'],
    ['/article/edition/2026-01-02', '今日', 'true'],
    ['/source/new', '情報源', 'true'],
  ])('%s では、「%s」だけを現在地として示すこと', (pathname, label, current) => {
    usePathname.mockReturnValue(pathname)

    render(<Header />)

    expect(screen.getByRole('link', { name: label })).toHaveAttribute('aria-current', current)
    expect(document.querySelectorAll('[aria-current]')).toHaveLength(1)
  })
})
