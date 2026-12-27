import { renderToString } from 'react-dom/server'

import { screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { beforeEach, describe, expect, it } from 'vitest'

import { ColorSchemeControl } from '@/components/layouts/ColorSchemeControl'
import { ThemeProvider } from '@/components/layouts/ThemeProvider'
import { render } from '@/tests/render'

const STORAGE_KEY = 'mantine-color-scheme-value'

beforeEach(() => localStorage.clear())

describe('ColorSchemeControl', () => {
  it('選んだことがなければ、「端末の設定に合わせる」を選んだ状態にすること', () => {
    render(<ColorSchemeControl />, { wrapper: ThemeProvider })

    expect(screen.getByRole('radiogroup', { name: '配色' })).toBeInTheDocument()
    expect(screen.getAllByRole('radio')).toHaveLength(3)
    expect(screen.getByRole('radio', { name: '端末の設定に合わせる' })).toBeChecked()
  })

  it.each([
    ['ライト', 'light'],
    ['ダーク', 'dark'],
  ])('「%s」を選ぶと、配色を変えてブラウザに覚えさせること', async (label, colorScheme) => {
    render(<ColorSchemeControl />, { wrapper: ThemeProvider })

    await userEvent.click(screen.getByRole('radio', { name: label }))

    expect(screen.getByRole('radio', { name: label })).toBeChecked()
    expect(document.documentElement).toHaveAttribute('data-mantine-color-scheme', colorScheme)
    expect(localStorage.getItem(STORAGE_KEY)).toBe(colorScheme)
  })

  it('前に選んだ値を、開き直したときにも選んだ状態にすること', () => {
    localStorage.setItem(STORAGE_KEY, 'dark')

    render(<ColorSchemeControl />, { wrapper: ThemeProvider })

    expect(screen.getByRole('radio', { name: 'ダーク' })).toBeChecked()
  })

  it('キーボードの矢印で選べて、フォーカスした項目の名前が見えること', async () => {
    localStorage.setItem(STORAGE_KEY, 'light')
    render(<ColorSchemeControl />, { wrapper: ThemeProvider })

    // jsdom には座標がなく、Tooltip は対象が隠れているとみなされて display: none になる。
    const findTooltip = (name: string) => screen.findByText(name, { selector: '[role=tooltip]' })

    await userEvent.tab()
    expect(await findTooltip('ライト')).toBeInTheDocument()
    await userEvent.keyboard('{ArrowRight}')

    expect(screen.getByRole('radio', { name: 'ダーク' })).toBeChecked()
    expect(localStorage.getItem(STORAGE_KEY)).toBe('dark')
    expect(await findTooltip('ダーク')).toBeInTheDocument()
  })

  it('hydration の前の HTML では、どれも選んだ状態にしないこと', () => {
    localStorage.setItem(STORAGE_KEY, 'dark')

    const html = renderToString(
      <ThemeProvider>
        <ColorSchemeControl />
      </ThemeProvider>,
    )

    expect(html).toContain('type="radio"')
    expect(html).not.toContain('checked=""')
  })
})
