'use client'

import { useReaction } from '../hooks/useReaction'
import { articleElementId } from '../lib/elementId'

import { ArticleEyecatch } from './ArticleEyecatch'
import { ArticleLink } from './ArticleLink'
import { ArticleMeta } from './ArticleMeta'
import { ReactionError } from './ReactionError'
import { ReadToggle } from './ReadToggle'

import type { Article } from '../api/types'

interface Props {
  article: Article
  onReadChange: (id: number, read: boolean) => void
}

export function ArticleItem({ article, onReadChange }: Props) {
  const { error, open, toggle } = useReaction(article, onReadChange)
  const { title, url, read, excerpt } = article

  return (
    <li id={articleElementId(article)} tabIndex={-1}>
      <div
        className={`relative isolate flex items-start gap-3 py-3 sm:gap-4 ${read ? 'text-(--color-read-content)' : ''}`}
      >
        <div className='min-w-0 flex-1'>
          <ArticleLink
            url={url}
            stretched
            className={`leading-snug wrap-anywhere ${read ? '' : 'font-semibold'}`}
            onOpen={open}
          >
            {title}
          </ArticleLink>
          {excerpt !== null && (
            <p
              className={`mt-1.5 line-clamp-3 text-sm leading-relaxed wrap-anywhere ${read ? '' : 'text-base-content/85'}`}
            >
              {excerpt}
            </p>
          )}
          <ArticleMeta article={article} className='mt-1.5' />
        </div>
        <ArticleEyecatch article={article} className='mt-1 mb-7 w-26 shrink-0 sm:w-36' />
        <ReadToggle title={title} read={read} onToggle={toggle} />
      </div>
      <ReactionError message={error} />
    </li>
  )
}
