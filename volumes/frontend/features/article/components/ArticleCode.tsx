import { useEffect, useState } from 'react'
import type { ReactNode } from 'react'

import classes from './ArticleCode.module.css'

import type { highlightCode } from '../lib/highlightCode'

type Highlighted = ReturnType<typeof highlightCode>
type HighlightedNode = NonNullable<Highlighted>[number]

function nodesOf(nodes: HighlightedNode[]): ReactNode[] {
  return nodes.map((node, index) => {
    if (node.type === 'text') return node.value
    if (node.type !== 'element') return null
    const names = node.properties.className as string[]
    const className = names.flatMap((name) => classes[name] ?? []).join(' ')
    return (
      // eslint-disable-next-line @eslint-react/no-array-index-key -- コードの並びは変わらない
      <span key={index} className={className}>
        {nodesOf(node.children as HighlightedNode[])}
      </span>
    )
  })
}

interface Props {
  code: string
  // 元のページが言語を示していなければ null。推定は4割近く外れるので、色を付けない。
  language: string | null
}

export function ArticleCode({ code, language }: Props) {
  const [highlighted, setHighlighted] = useState<{ code: string; nodes: Highlighted } | null>(null)

  useEffect(() => {
    if (language === null) return
    let ignored = false
    // 色分けの部品は大きいので、言語の分かるコードがある記事でだけ読み込む。読み込めなければ、色を付けない。
    import('../lib/highlightCode')
      .then((module) => {
        if (!ignored) setHighlighted({ code, nodes: module.highlightCode(code, language) })
      })
      .catch(() => undefined)
    return () => {
      ignored = true
    }
  }, [code, language])

  const nodes = highlighted?.code === code ? highlighted.nodes : null

  return (
    // eslint-disable-next-line jsx-a11y-x/no-noninteractive-tabindex -- はみ出したコードを、キーボードでも横に動かせるようにする
    <pre tabIndex={0}>
      <code>{nodes ? nodesOf(nodes) : code}</code>
    </pre>
  )
}
