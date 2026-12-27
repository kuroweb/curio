import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'

import { useReadingKeys } from '@/features/article/hooks/useReadingKeys'

const noop = () => undefined

function Page({ onToggle = noop, onSave = noop, onHelp = noop, dialog = false }) {
  useReadingKeys(onHelp)

  return (
    <>
      <input aria-label='検索' data-reading-search />
      <ul>
        {['記事1', '記事2'].map((title) => (
          <li key={title} data-reading-item>
            <a href='https://example.com/' data-reading-link>
              {title}
            </a>
            <button type='button' data-reading-read onClick={onToggle}>
              既読にする: {title}
            </button>
            <button type='button' data-reading-save onClick={onSave}>
              あとで読む: {title}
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

  it('m で既読を、s で「あとで読む」を、選んでいる記事だけ切り替えること', async () => {
    const user = userEvent.setup()
    const onToggle = vi.fn()
    const onSave = vi.fn()
    render(<Page onToggle={onToggle} onSave={onSave} />)

    await user.keyboard('ms')
    expect(onToggle).not.toHaveBeenCalled()
    expect(onSave).not.toHaveBeenCalled()
    await user.keyboard('jm')
    expect(onToggle).toHaveBeenCalledTimes(1)
    expect(onSave).not.toHaveBeenCalled()
    await user.keyboard('s')
    expect(onSave).toHaveBeenCalledTimes(1)
  })

  it('記事を読む画面では、記事を選ばなくても m と s が効き、v で元の記事を開くこと', async () => {
    const user = userEvent.setup()
    const onRead = vi.fn()
    const onSave = vi.fn()
    const onOriginal = vi.fn()
    function Reader() {
      useReadingKeys(noop)
      return (
        <article data-reading-page>
          <button type='button' data-reading-read onClick={onRead} />
          <button type='button' data-reading-save onClick={onSave} />
          <button type='button' data-reading-original onClick={onOriginal} />
        </article>
      )
    }
    render(<Reader />)

    await user.keyboard('jmsv')

    for (const handler of [onRead, onSave, onOriginal]) expect(handler).toHaveBeenCalledTimes(1)
  })

  it('/ で検索の欄へ移り、? でキーの一覧を開くこと', async () => {
    const user = userEvent.setup()
    const onHelp = vi.fn()
    render(<Page onHelp={onHelp} />)

    await user.keyboard('?')
    expect(onHelp).toHaveBeenCalledTimes(1)
    await user.keyboard('/')
    expect(screen.getByRole('textbox', { name: '検索' })).toHaveFocus()
    expect(screen.getByRole('textbox', { name: '検索' })).toHaveValue('')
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
