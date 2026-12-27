'use client'

import { useReaction } from '../hooks/useReaction'

import { ArticleLink } from './ArticleLink'
import { ReactionError } from './ReactionError'

import type { Article } from '../api/types'

interface ItemProps {
  article: Article
  onReadChange: (id: number, read: boolean) => void
}

function ArticleTitleItem({ article, onReadChange }: ItemProps) {
  const { error, open } = useReaction(article, onReadChange)

  return (
    <li>
      <ArticleLink
        url={article.url}
        className={`block py-1.5 text-sm wrap-anywhere ${article.read ? 'text-(--color-read-content)' : 'text-base-content'}`}
        onOpen={open}
      >
        {article.title}
        {article.read && <span className='sr-only'>（既読）</span>}
      </ArticleLink>
      <ReactionError message={error} />
    </li>
  )
}

interface Props {
  label: string
  articles: Article[]
  onReadChange: (id: number, read: boolean) => void
}

export function ArticleTitleList({ label, articles, onReadChange }: Props) {
  return (
    <ul aria-label={label}>
      {articles.map((article) => (
        <ArticleTitleItem key={article.id} article={article} onReadChange={onReadChange} />
      ))}
    </ul>
  )
}
