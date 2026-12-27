/* eslint-disable @eslint-react/no-array-index-key -- 本文の並びは変わらず、同じ文もあるので、順番のほかに見分けるものがない。 */
import { memo } from 'react'

import { Title } from '@mantine/core'

import { parseBody } from '../lib/body'

import classes from './ArticleBody.module.css'
import { ArticleImage } from './ArticleImage'

import type { BodyBlock, ListItem } from '../lib/body'
import type { TitleOrder } from '@mantine/core'

function List({ items }: { items: ListItem[] }) {
  const groups: { item: ListItem; children: ListItem[] }[] = []
  for (const item of items) {
    const last = groups.at(-1)
    if (last && item.depth > items[0].depth) last.children.push(item)
    else groups.push({ item, children: [] })
  }
  const Tag = items[0].number === null ? 'ul' : 'ol'

  return (
    <Tag>
      {groups.map(({ item, children }, index) => (
        <li key={index} value={item.number ?? undefined}>
          {item.text}
          {children.length > 0 && <List items={children} />}
        </li>
      ))}
    </Tag>
  )
}

function Block({ block, topLevel }: { block: BodyBlock; topLevel: number }) {
  switch (block.type) {
    case 'heading':
      return (
        <Title order={Math.min(block.level - topLevel + 2, 6) as TitleOrder}>{block.text}</Title>
      )
    case 'paragraph':
      return <p>{block.text}</p>
    case 'list':
      return <List items={block.items} />
    case 'image':
      return <ArticleImage image={block} />
    case 'code':
      return (
        // eslint-disable-next-line jsx-a11y-x/no-noninteractive-tabindex -- はみ出したコードを、キーボードでも横に動かせるようにする
        <pre tabIndex={0}>
          <code>{block.text}</code>
        </pre>
      )
    case 'table':
      return (
        // eslint-disable-next-line jsx-a11y-x/no-noninteractive-tabindex -- はみ出した表を、キーボードでも横に動かせるようにする
        <div className={classes.table} role='group' aria-label='表' tabIndex={0}>
          <table>
            {block.head && (
              <thead>
                <tr>
                  {block.head.map((cell, index) => (
                    <th key={index} scope='col'>
                      {cell}
                    </th>
                  ))}
                </tr>
              </thead>
            )}
            <tbody>
              {block.rows.map((row, index) => (
                <tr key={index}>
                  {row.map((cell, column) => (
                    <td key={column}>{cell}</td>
                  ))}
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )
  }
}

export const ArticleBody = memo(function ArticleBody({ text }: { text: string }) {
  const blocks = parseBody(text)
  // 元のページの見出しの始まりは h1 から h3 までさまざまなので、題名のすぐ下に揃える。
  const topLevel = Math.min(
    ...blocks.map((block) => (block.type === 'heading' ? block.level : Infinity)),
  )

  return (
    <div className={classes.body}>
      {blocks.map((block, index) => (
        <Block key={index} block={block} topLevel={topLevel} />
      ))}
    </div>
  )
})
