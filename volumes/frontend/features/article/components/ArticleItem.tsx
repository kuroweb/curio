'use client'

import { useArticleActions } from '../hooks/useArticleActions'
import { articleElementId } from '../lib/elementId'
import { articleTitle } from '../lib/title'

import { ActionErrors } from './ActionErrors'
import { ArticleEyecatch } from './ArticleEyecatch'
import { ArticleFooter } from './ArticleFooter'
import classes from './ArticleItem.module.css'
import { ArticleLabels } from './ArticleLabels'
import { ArticleLink } from './ArticleLink'
import { Excerpt } from './Excerpt'
import { OriginalTitle } from './OriginalTitle'
import { Summary } from './Summary'

import type { Article } from '../api/types'
import type { ArticleLayout } from '../hooks/useArticleLayout'
import type { ChangeArticle } from '../lib/change'
import type { DateFormat } from './ArticleOrigin'

interface Props {
  article: Article
  layout: ArticleLayout
  dateFormat?: DateFormat
  onChange: ChangeArticle
}

export function ArticleItem({ article, layout, dateFormat, onChange }: Props) {
  const { errors, toggleRead, toggleSaved } = useArticleActions(article, onChange)
  const { read, excerpt } = article
  const title = articleTitle(article)
  const summary = article.digest?.summary ?? null
  const detail = layout === 'detail'

  return (
    <li id={articleElementId(article)} tabIndex={-1} data-reading-item className={classes.item}>
      <div
        className={`${classes.body} ${detail ? '' : classes.titleOnly}`}
        data-read={read || undefined}
      >
        <div className={classes.heading}>
          {detail && <ArticleLabels article={article} />}
          <div className={classes.title}>
            <ArticleLink article={article} stretched onChange={onChange}>
              {title}
            </ArticleLink>
          </div>
          <OriginalTitle article={article} />
        </div>
        {detail && (
          <div className={classes.eyecatch}>
            <ArticleEyecatch article={article} faded={read} />
          </div>
        )}
        {detail && summary !== null && (
          <div className={classes.text}>
            <Summary>{summary}</Summary>
          </div>
        )}
        {detail && summary === null && excerpt !== null && (
          <div className={classes.text}>
            <Excerpt>{excerpt}</Excerpt>
          </div>
        )}
        <div className={classes.footer}>
          <ArticleFooter
            title={title}
            article={article}
            labeled={!detail}
            dateFormat={dateFormat}
            onToggleRead={toggleRead}
            onToggleSaved={toggleSaved}
          />
        </div>
      </div>
      <ActionErrors errors={errors} />
    </li>
  )
}
