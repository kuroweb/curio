'use client'

import { useReaction } from '../hooks/useReaction'

import { ArticleEyecatch } from './ArticleEyecatch'
import { ArticleLink } from './ArticleLink'
import { ArticleMeta } from './ArticleMeta'
import { ArticleTitleList } from './ArticleTitleList'
import { ReactionError } from './ReactionError'
import { ReadToggle } from './ReadToggle'

import type { EditionTopic } from '../api/types'

const LAYOUTS = {
  front: {
    body: 'flex flex-col-reverse gap-4 sm:flex-row',
    image: 'w-full shrink-0 self-start sm:w-72',
    headline: 'text-2xl leading-snug font-bold',
  },
  main: {
    body: 'flex gap-3',
    image: 'mt-1 w-26 shrink-0 self-start',
    headline: 'leading-snug font-semibold',
  },
  brief: { body: '', image: null, headline: 'leading-snug' },
}

interface Props {
  topic: EditionTopic
  onReadChange: (id: number, read: boolean) => void
}

export function TopicItem({ topic, onReadChange }: Props) {
  const [article, ...others] = topic.articles
  const { error, open, toggle } = useReaction(article, onReadChange)
  const { headline, summary, reason } = topic
  const { read } = article
  const layout = LAYOUTS[topic.section]

  return (
    <article>
      <div className={`relative isolate py-3 ${read ? 'text-(--color-read-content)' : ''}`}>
        <div className={layout.body}>
          <div className='min-w-0 flex-1'>
            <h3 className={`text-pretty wrap-anywhere [word-break:auto-phrase] ${layout.headline}`}>
              <ArticleLink url={article.url} stretched className='' onOpen={open}>
                {headline}
              </ArticleLink>
            </h3>
            {summary !== null && (
              <p
                className={`mt-2 text-sm leading-relaxed wrap-anywhere ${read ? '' : 'text-base-content/85'}`}
              >
                {summary}
              </p>
            )}
            {reason !== null && (
              <p
                className={`mt-2 border-l-2 pl-2.5 text-sm leading-relaxed wrap-anywhere ${read ? 'border-base-300' : 'border-primary text-base-content/75'}`}
              >
                <span className='sr-only'>重要と見た理由: </span>
                {reason}
              </p>
            )}
          </div>
          {layout.image !== null && <ArticleEyecatch article={article} className={layout.image} />}
        </div>
        {others.length > 0 && (
          <div className='relative z-2 mt-2 w-fit max-w-full'>
            <p className={`text-sm ${read ? '' : 'text-base-content/75'}`}>同じ話題の記事</p>
            <ArticleTitleList
              label={`同じ話題の記事: ${headline}`}
              articles={others}
              onReadChange={onReadChange}
            />
          </div>
        )}
        <ArticleMeta article={article} className='mt-3 pr-22' />
        <ReadToggle title={headline} read={read} onToggle={toggle} />
      </div>
      <ReactionError message={error} />
    </article>
  )
}
