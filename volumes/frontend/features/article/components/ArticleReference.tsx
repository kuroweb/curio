'use client'

import { VisuallyHidden } from '@mantine/core'

import { articleTitle } from '../lib/title'

import { ArticleLink } from './ArticleLink'
import classes from './ArticleReference.module.css'

import type { Article } from '../api/types'
import type { ChangeArticle } from '../lib/change'

interface Props {
  article: Article
  number: number
  onChange: ChangeArticle
}

export function ArticleReference({ article, number, onChange }: Props) {
  const title = articleTitle(article)

  return (
    <span className={classes.reference} title={title}>
      <ArticleLink article={article} onChange={onChange}>
        <span className={classes.number}>{number}</span>
        <VisuallyHidden>: {title}</VisuallyHidden>
      </ArticleLink>
    </span>
  )
}
