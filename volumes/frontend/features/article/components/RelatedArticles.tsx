'use client'

import { Text, VisuallyHidden } from '@mantine/core'

import { articleTitle } from '../lib/title'

import { ArticleLabels } from './ArticleLabels'
import { ArticleLink } from './ArticleLink'
import { OriginalTitle } from './OriginalTitle'
import classes from './RelatedArticles.module.css'

import type { Article, EditionTopic } from '../api/types'
import type { ChangeArticle } from '../lib/change'

interface ItemProps {
  article: Article
  readingOrder: EditionTopic[]
  onChange: ChangeArticle
}

function RelatedArticle({ article, readingOrder, onChange }: ItemProps) {
  const { read } = article

  return (
    <li className={classes.item} data-read={read || undefined}>
      <ArticleLink article={article} readingOrder={readingOrder} onChange={onChange}>
        {articleTitle(article)}
        {read && <VisuallyHidden>（既読）</VisuallyHidden>}
      </ArticleLink>
      <OriginalTitle article={article} />
      <ArticleLabels article={article} />
    </li>
  )
}

interface Props {
  headline: string
  articles: Article[]
  readingOrder: EditionTopic[]
  onChange: ChangeArticle
}

export function RelatedArticles({ headline, articles, readingOrder, onChange }: Props) {
  return (
    <div className={classes.related}>
      <Text size='xs' fw={600} c='dimmed'>
        同じ話題の記事
      </Text>
      <ul aria-label={`同じ話題の記事: ${headline}`} className={classes.list}>
        {articles.map((article) => (
          <RelatedArticle
            key={article.id}
            article={article}
            readingOrder={readingOrder}
            onChange={onChange}
          />
        ))}
      </ul>
    </div>
  )
}
