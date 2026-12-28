import { fireEvent, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it } from 'vitest'

import { ArticleImage } from '@/features/article/components/ArticleImage'

import { render } from '../../../render'

const image = { url: 'https://example.com/a.png', alt: '構成図', caption: '図1 流れ' }

function load(width: number, height: number) {
  const element = screen.getByRole('img', { name: '構成図' })
  Object.defineProperties(element, {
    naturalWidth: { value: width },
    naturalHeight: { value: height },
  })
  fireEvent.load(element)
}

describe('ArticleImage', () => {
  it('参照元を送らずに画像を読み込み、押すと大きく表示すること', async () => {
    render(<ArticleImage {...image} />)
    load(800, 600)

    expect(screen.getByRole('img', { name: '構成図' })).toHaveAttribute(
      'referrerpolicy',
      'no-referrer',
    )
    await userEvent.click(screen.getByRole('button', { name: '画像を大きく表示: 構成図' }))
    expect(await screen.findByRole('dialog', { name: '画像' })).toBeVisible()
  })

  it('読み込めない画像は、説明も出さないこと', () => {
    render(<ArticleImage {...image} />)
    fireEvent.error(screen.getByRole('img', { name: '構成図' }))

    expect(screen.queryByRole('img')).not.toBeInTheDocument()
    expect(screen.queryByText('図1 流れ')).not.toBeInTheDocument()
  })

  it('小さい画像は、読み込んだあとに消すこと', () => {
    render(<ArticleImage {...image} />)
    load(48, 48)

    expect(screen.queryByRole('img')).not.toBeInTheDocument()
  })

  it('大きさが小さいと分かっている画像は、読み込む前から出さないこと', () => {
    render(<ArticleImage {...image} width={48} height={48} />)

    expect(screen.queryByRole('img')).not.toBeInTheDocument()
  })

  it.each([
    [0, 0],
    [75, 150],
    [1250, 133],
  ])('大きさの分からない画像と、片方だけが小さい画像は残すこと（%i x %i）', (width, height) => {
    render(<ArticleImage {...image} />)
    load(width, height)

    expect(screen.getByRole('img', { name: '構成図' })).toBeInTheDocument()
  })
})
