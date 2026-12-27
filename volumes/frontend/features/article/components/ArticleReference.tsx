'use client'

import { VisuallyHidden } from '@mantine/core'

import { useArticleActions } from '../hooks/useArticleActions'
import { articleTitle } from '../lib/title'

import { ActionErrors } from './ActionErrors'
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
  const { errors, open } = useArticleActions(article, onChange)
  const { url } = article
  const title = articleTitle(article)

  return (
    <>
      <span className={classes.reference} title={title}>
        <ArticleLink url={url} onOpen={open}>
          <span className={classes.number}>{number}</span>
          <VisuallyHidden>: {title}</VisuallyHidden>
        </ArticleLink>
      </span>
      <ActionErrors errors={errors} />
    </>
  )
}
