import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'

import { useReadingKeys } from '@/features/article/hooks/useReadingKeys'

function Page({ onToggle = () => undefined, dialog = false }) {
  useReadingKeys()

  return (
    <>
      <input aria-label='検索' />
      <ul>
        {['記事1', '記事2'].map((title) => (
          <li key={title} data-reading-item>
            <a href='https://example.com/' data-reading-link>
              {title}
            </a>
            <button type='button' data-reading-toggle onClick={onToggle}>
              既読にする: {title}
            </button>
          </li>
        ))}
        <li data-reading-item tabIndex={-1} aria-label='URL のない記事' />
      </ul>
      {dialog && <div role='dialog' aria-label='確認' />}
    </>
  )
}

describe('useReadingKeys', () => {
  it('j で次、k で前の記事へ移り、端では動かないこと', async () => {
    const user = userEvent.setup()
    render(<Page />)

    await user.keyboard('j')
    expect(screen.getByRole('link', { name: '記事1' })).toHaveFocus()
    await user.keyboard('k')
    expect(screen.getByRole('link', { name: '記事1' })).toHaveFocus()
    await user.keyboard('jj')
    expect(screen.getByRole('listitem', { name: 'URL のない記事' })).toHaveFocus()
    await user.keyboard('j')
    expect(screen.getByRole('listitem', { name: 'URL のない記事' })).toHaveFocus()
    await user.keyboard('k')
    expect(screen.getByRole('link', { name: '記事2' })).toHaveFocus()
  })

  it('m で、選んでいる記事の既読だけを切り替えること', async () => {
    const user = userEvent.setup()
    const onToggle = vi.fn()
    render(<Page onToggle={onToggle} />)

    await user.keyboard('m')
    expect(onToggle).not.toHaveBeenCalled()
    await user.keyboard('jm')
    expect(onToggle).toHaveBeenCalledTimes(1)
  })

  it('入力中は、文字として入ること', async () => {
    const user = userEvent.setup()
    render(<Page />)
    const input = screen.getByRole('textbox', { name: '検索' })

    await user.type(input, 'jkm')

    expect(input).toHaveValue('jkm')
    expect(input).toHaveFocus()
  })

  it('修飾キーを押している間と、ダイアログを開いている間は動かないこと', async () => {
    const user = userEvent.setup()
    const { rerender } = render(<Page />)

    await user.keyboard('{Control>}j{/Control}{Meta>}j{/Meta}')
    expect(document.body).toHaveFocus()

    rerender(<Page dialog />)
    await user.keyboard('j')
    expect(document.body).toHaveFocus()
  })
})
