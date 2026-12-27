'use client'

import { Text, VisuallyHidden } from '@mantine/core'

import { useArticleActions } from '../hooks/useArticleActions'
import { articleTitle } from '../lib/title'

import { ActionErrors } from './ActionErrors'
import { ArticleLabels } from './ArticleLabels'
import { ArticleLink } from './ArticleLink'
import { OriginalTitle } from './OriginalTitle'
import classes from './RelatedArticles.module.css'

import type { Article } from '../api/types'
import type { ChangeArticle } from '../lib/change'

interface ItemProps {
  article: Article
  onChange: ChangeArticle
}

function RelatedArticle({ article, onChange }: ItemProps) {
  const { errors, open } = useArticleActions(article, onChange)
  const { url, read } = article

  return (
    <li className={classes.item} data-read={read || undefined}>
      <ArticleLink url={url} onOpen={open}>
        {articleTitle(article)}
        {read && <VisuallyHidden>（既読）</VisuallyHidden>}
      </ArticleLink>
      <OriginalTitle article={article} />
      <ArticleLabels article={article} />
      <ActionErrors errors={errors} />
    </li>
  )
}

interface Props {
  headline: string
  articles: Article[]
  onChange: ChangeArticle
}

export function RelatedArticles({ headline, articles, onChange }: Props) {
  return (
    <div className={classes.related}>
      <Text size='xs' fw={600} c='dimmed'>
        同じ話題の記事
      </Text>
      <ul aria-label={`同じ話題の記事: ${headline}`} className={classes.list}>
        {articles.map((article) => (
          <RelatedArticle key={article.id} article={article} onChange={onChange} />
        ))}
      </ul>
    </div>
  )
}
