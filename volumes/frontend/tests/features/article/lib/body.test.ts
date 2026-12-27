import { describe, expect, it } from 'vitest'

import { parseBody } from '@/features/article/lib/body'

describe('parseBody', () => {
  it('見出し、段落、箇条書き、コード、表に分けること', () => {
    const text = [
      '## 見出し',
      '段落 # 印のない文',
      '- 一',
      '  2. 中',
      '````',
      '# コード',
      '```',
      '````',
      '| 版 | a\\|b |',
      '| --- | --- |',
      '|  | 2 |',
    ].join('\n')

    expect(parseBody(text)).toEqual([
      { type: 'heading', level: 2, text: '見出し' },
      { type: 'paragraph', text: '段落 # 印のない文' },
      {
        type: 'list',
        items: [
          { depth: 0, number: null, text: '一' },
          { depth: 1, number: 2, text: '中' },
        ],
      },
      { type: 'code', text: '# コード\n```' },
      { type: 'table', head: ['版', 'a|b'], rows: [['', '2']] },
    ])
  })

  it('\\ を付けた行を、印と同じ文字で始まる段落として読むこと', () => {
    const lines = ['# of users', '- 注意', '1. はじめに', '| a |', '```', '![a', ': 注', '\\# a']

    expect(parseBody([...lines.map((line) => `\\${line}`), '\\a'].join('\n'))).toEqual(
      [...lines, '\\a'].map((text) => ({ type: 'paragraph', text })),
    )
  })

  it('画像と、次の行の説明を読み、途中で切れた画像を除くこと', () => {
    const text = [
      '![図 [1] (甲)](https://example.com/a_(1).png){width=800 height=600}',
      ': 図1 流れ',
      '![](http://example.com/b.png)',
      '![](javascript:alert(1))',
      '![図](https://example.com/c.pn',
    ]

    expect(parseBody(text.join('\n'))).toEqual([
      {
        type: 'image',
        url: 'https://example.com/a_(1).png',
        alt: '図 [1] (甲)',
        width: 800,
        height: 600,
        caption: '図1 流れ',
      },
      { type: 'image', url: 'http://example.com/b.png', alt: '', caption: null },
      { type: 'paragraph', text: '![](javascript:alert(1))' },
    ])
  })

  it('見出しの行がない表と、途中で切れたコードを読むこと', () => {
    expect(parseBody('| a | b |\n```\n1\n2')).toEqual([
      { type: 'table', head: null, rows: [['a', 'b']] },
      { type: 'code', text: '1\n2' },
    ])
  })
})
