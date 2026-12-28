'use client'

import { useState } from 'react'

import { Title } from '@mantine/core'

import { findNextTopic } from '../lib/readingOrder'

import { ArticleEyecatch } from './ArticleEyecatch'
import { ArticleLink } from './ArticleLink'
import { ArticleOrigin } from './ArticleOrigin'
import classes from './NextTopic.module.css'

interface Props {
  articleId: number
}

export function NextTopic({ articleId }: Props) {
  const [next] = useState(() => findNextTopic(articleId))
  if (next === null) return null
  const { topic, topics } = next
  const [article] = topic.articles

  return (
    <section aria-labelledby='next-topic' className={classes.next}>
      <Title order={2} id='next-topic' className={classes.label}>
        次の話題
      </Title>
      <div className={classes.body}>
        <div className={classes.text}>
          <div className={classes.headline}>
            <ArticleLink
              article={article}
              stretched
              replace
              readingOrder={topics}
              onChange={() => {}}
            >
              {topic.headline}
            </ArticleLink>
          </div>
          <ArticleOrigin article={article} />
        </div>
        <ArticleEyecatch article={article} />
      </div>
    </section>
  )
}
