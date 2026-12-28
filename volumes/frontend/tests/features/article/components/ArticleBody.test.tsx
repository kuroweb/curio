import { screen, within } from '@testing-library/react'
import { describe, expect, it } from 'vitest'

import { ArticleBody } from '@/features/article/components/ArticleBody'

import { render } from '../../../render'

describe('ArticleBody', () => {
  it('見出しの大きさを題名のすぐ下に揃え、飾りとリンクを残すこと', () => {
    render(
      <ArticleBody html='<h3>節</h3><p>これは<strong>太字</strong>と<a href="https://example.com/a">リンク</a></p><h4>小節</h4>' />,
    )

    expect(screen.getByRole('heading', { level: 2, name: '節' })).toBeInTheDocument()
    expect(screen.getByRole('heading', { level: 3, name: '小節' })).toBeInTheDocument()
    expect(screen.getByText('太字').tagName).toBe('STRONG')
    expect(screen.getByRole('link', { name: 'リンク' })).toHaveAttribute(
      'href',
      'https://example.com/a',
    )
    expect(screen.getByRole('link', { name: 'リンク' })).toHaveAttribute(
      'rel',
      'noopener noreferrer',
    )
  })

  it('番号の始まり、結合したセル、説明の付いた画像を出すこと', () => {
    render(
      <ArticleBody
        html={
          '<ol start="3"><li>手順</li><li value="9">続き</li></ol>' +
          '<table><thead><tr><th colspan="2">版</th></tr></thead><tbody><tr><td>4</td><td>5</td></tr></tbody></table>' +
          '<figure><img src="https://example.com/a.png" alt="構成図" width="800" height="600"><figcaption>図の<em>説明</em></figcaption></figure>'
        }
      />,
    )

    expect(screen.getByRole('list')).toHaveAttribute('start', '3')
    expect(screen.getByText('続き').closest('li')).toHaveAttribute('value', '9')
    const table = within(screen.getByRole('group', { name: '表' }))
    expect(table.getByRole('columnheader', { name: '版' })).toHaveAttribute('colspan', '2')
    expect(screen.getByRole('img', { name: '構成図' })).toHaveAttribute('width', '800')
    expect(screen.getByText('説明').closest('figcaption')).toHaveTextContent('図の説明')
  })

  it('表の長い文のセルだけに、印を付けること', () => {
    render(
      <ArticleBody html='<table><tbody><tr><td>一一一一一一一一一一一</td><td>一一一一一一一一一一一一</td><td>Ruby on Rails 8.1</td><td>Ruby on Rails 8.1 released</td></tr></tbody></table>' />,
    )

    const cells = screen.getAllByRole('cell')
    expect(cells.map((cell) => cell.hasAttribute('data-long'))).toEqual([false, true, false, true])
  })

  it('決めたタグと属性のほかは、画面に入れないこと', () => {
    const { container } = render(
      <ArticleBody
        html={
          '<p class="x" style="color:red" onclick="alert(1)">文<a href="javascript:alert(1)">行き先</a></p>' +
          '<script>alert(1)</script><iframe src="https://example.com"></iframe><p>&lt;img src=x onerror=alert(1)&gt;</p>' +
          '<figure><img src="/api/v1/article/articles" alt="図"></figure>'
        }
      />,
    )

    expect(container.querySelector('script, iframe, img, a, [onclick], [style]')).toBeNull()
    expect(screen.getByText('<img src=x onerror=alert(1)>')).toBeInTheDocument()
  })

  it('言語の分かるコードにだけ、文字を変えずに色を付けること', async () => {
    const { container } = render(
      <ArticleBody
        html={
          '<pre><code data-language="ruby">def a\n  "&lt;b&gt;"\nend</code></pre>' +
          '<pre><code>def b</code></pre><pre><code data-language="unknown">def c</code></pre>'
        }
      />,
    )

    expect(await screen.findByText('def')).toBeInTheDocument()
    const codes = [...container.querySelectorAll('pre')]
    expect(codes.map((code) => code.textContent)).toEqual(['def a\n  "<b>"\nend', 'def b', 'def c'])
    expect(codes.map((code) => code.querySelector('span') !== null)).toEqual([true, false, false])
  })
})
