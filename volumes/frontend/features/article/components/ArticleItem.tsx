'use client'

import { Text } from '@mantine/core'

import { useArticleActions } from '../hooks/useArticleActions'
import { articleElementId } from '../lib/elementId'

import { ActionErrors } from './ActionErrors'
import { ArticleEyecatch } from './ArticleEyecatch'
import { ArticleFooter } from './ArticleFooter'
import classes from './ArticleItem.module.css'
import { ArticleLabels } from './ArticleLabels'
import { ArticleLink } from './ArticleLink'

import type { Article } from '../api/types'
import type { ArticleLayout } from '../hooks/useArticleLayout'
import type { ChangeArticle } from '../lib/change'

interface Props {
  article: Article
  layout: ArticleLayout
  onChange: ChangeArticle
}

export function ArticleItem({ article, layout, onChange }: Props) {
  const { errors, open, toggleRead, toggleSaved } = useArticleActions(article, onChange)
  const { title: originalTitle, url, read, excerpt, digest } = article
  const title = digest?.title ?? originalTitle
  const summary = digest?.summary ?? null
  const detail = layout === 'detail'

  return (
    <li id={articleElementId(article)} tabIndex={-1} data-reading-item className={classes.item}>
      <div
        className={`${classes.body} ${detail ? '' : classes.titleOnly}`}
        data-read={read || undefined}
      >
        <div>
          {detail && <ArticleLabels article={article} />}
          <div className={classes.title}>
            <ArticleLink url={url} stretched onOpen={open}>
              {title}
            </ArticleLink>
          </div>
          {title !== originalTitle && (
            <Text size='xs' c='dimmed' lineClamp={2}>
              {originalTitle}
            </Text>
          )}
          {detail && summary !== null && <Text className={classes.excerpt}>{summary}</Text>}
          {detail && summary === null && excerpt !== null && (
            <Text lineClamp={3} className={classes.excerpt}>
              {excerpt}
            </Text>
          )}
        </div>
        {detail && (
          <div className={classes.eyecatch}>
            <ArticleEyecatch article={article} faded={read} />
          </div>
        )}
        <div className={classes.footer}>
          <ArticleFooter
            title={title}
            article={article}
            labeled={!detail}
            onToggleRead={toggleRead}
            onToggleSaved={toggleSaved}
          />
        </div>
      </div>
      <ActionErrors errors={errors} />
    </li>
  )
}
