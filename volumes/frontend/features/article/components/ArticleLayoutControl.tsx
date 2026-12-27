import { SegmentedControl } from '@mantine/core'

import type { ArticleLayout } from '../hooks/useArticleLayout'

const OPTIONS: { value: ArticleLayout; label: string }[] = [
  { value: 'detail', label: '画像あり' },
  { value: 'title', label: '見出しだけ' },
]

interface Props {
  value: ArticleLayout
  onChange: (value: ArticleLayout) => void
}

export function ArticleLayoutControl({ value, onChange }: Props) {
  return (
    <SegmentedControl aria-label='記事の見せ方' data={OPTIONS} value={value} onChange={onChange} />
  )
}
