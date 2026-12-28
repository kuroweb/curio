import { createElement } from 'react'
import type { ReactNode } from 'react'

import { ArticleCode } from './ArticleCode'
import { ArticleImage } from './ArticleImage'

const HEADINGS = ['h1', 'h2', 'h3', 'h4', 'h5', 'h6']
// 属性を付けずに、そのまま出すタグ。
const PLAIN_TAGS = new Set([
  ...['p', 'br', 'hr', 'ul', 'dl', 'dt', 'dd', 'blockquote', 'figcaption', 'caption'],
  ...['thead', 'tbody', 'tr', 'details', 'summary', 'aside', 'article', 'header'],
  ...['strong', 'em', 'del', 'code', 'sub', 'sup', 'kbd', 'mark'],
])

function numberOf(element: Element, name: string): number | undefined {
  const value = element.getAttribute(name)
  return value !== null && /^\d+$/.test(value) ? Number(value) : undefined
}

// 1行で書くと11em を超えるか。半角の文字は0.5em と数える。
function isLongCell(text: string): boolean {
  return [...text.trim()].reduce((em, char) => em + (/[ -~]/.test(char) ? 0.5 : 1), 0) > 11
}

function Table({ children }: { children: ReactNode }) {
  return (
    // eslint-disable-next-line jsx-a11y-x/no-noninteractive-tabindex -- はみ出した表を、キーボードでも横に動かせるようにする
    <div role='group' aria-label='表' tabIndex={0} data-scroll>
      <table>{children}</table>
    </div>
  )
}

const HTTP_URL = /^https?:\/\//

// HTML をそのまま画面に入れず、決めたタグと属性だけを React の要素にする。
export function bodyElements(html: string): ReactNode {
  // 解析しただけの文書では、スクリプトは動かず、画像も読み込まれない。
  const { body } = new DOMParser().parseFromString(html, 'text/html')
  // 元のページの見出しの始まりは h1 から h3 までさまざまなので、題名のすぐ下に揃える。
  const topLevel = HEADINGS.findIndex((tag) => body.querySelector(tag) !== null)

  function children(parent: Element): ReactNode[] {
    return [...parent.childNodes].map((node, index) =>
      node instanceof Element ? elementOf(node, index) : node.textContent,
    )
  }

  function elementOf(element: Element, key: number): ReactNode {
    const tag = element.localName
    if (HEADINGS.includes(tag)) {
      const level = Math.min(HEADINGS.indexOf(tag) - topLevel + 2, 6)
      // 目次から移ったときに、フォーカスを受ける。
      return createElement(`h${level}`, { key, tabIndex: -1 }, ...children(element))
    }
    if (PLAIN_TAGS.has(tag)) {
      return createElement(
        tag,
        { key, 'data-kind': element.getAttribute('data-kind') ?? undefined },
        ...children(element),
      )
    }
    switch (tag) {
      case 'a': {
        const href = element.getAttribute('href') ?? ''
        if (!HTTP_URL.test(href)) return children(element)
        return (
          <a key={key} href={href} target='_blank' rel='noopener noreferrer'>
            {children(element)}
          </a>
        )
      }
      case 'figure': {
        const image = element.querySelector(':scope > img')
        const caption = element.querySelector('figcaption')
        const src = image?.getAttribute('src') ?? ''
        if (!image || !HTTP_URL.test(src)) return <figure key={key}>{children(element)}</figure>
        return (
          <ArticleImage
            key={key}
            url={src}
            alt={image.getAttribute('alt') ?? ''}
            width={numberOf(image, 'width')}
            height={numberOf(image, 'height')}
            caption={caption && children(caption)}
          />
        )
      }
      case 'pre':
        return (
          <ArticleCode
            key={key}
            code={element.textContent}
            language={element.querySelector('code')?.getAttribute('data-language') ?? null}
          />
        )
      case 'table':
        return <Table key={key}>{children(element)}</Table>
      case 'ol':
        return (
          <ol key={key} start={numberOf(element, 'start')}>
            {children(element)}
          </ol>
        )
      case 'li':
        return (
          <li key={key} value={numberOf(element, 'value')}>
            {children(element)}
          </li>
        )
      case 'th':
      case 'td': {
        const attributes = {
          colSpan: numberOf(element, 'colspan'),
          rowSpan: numberOf(element, 'rowspan'),
          'data-long': isLongCell(element.textContent) || undefined,
        }
        return createElement(tag, { key, ...attributes }, ...children(element))
      }
      default:
        return children(element)
    }
  }

  return children(body)
}
