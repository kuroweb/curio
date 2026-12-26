import { ArticleItem } from './ArticleItem'

import type { Article } from '../api/types'

interface Props {
  label: string
  articles: Article[]
  onReadChange: (id: number, read: boolean) => void
}

export function ArticleList({ label, articles, onReadChange }: Props) {
  return (
    <ul aria-label={label} className='divide-y divide-base-300 border-y border-base-300'>
      {articles.map((article) => (
        <ArticleItem key={article.id} article={article} onReadChange={onReadChange} />
      ))}
    </ul>
  )
}
