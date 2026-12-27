'use client'

import { Title, VisuallyHidden } from '@mantine/core'

import { LinkButton } from '@/components/ui/LinkButton'

import { useArticleActions } from '../hooks/useArticleActions'
import { deepDivePath } from '../lib/path'

import { ActionErrors } from './ActionErrors'
import { ArticleEyecatch } from './ArticleEyecatch'
import { ArticleFooter } from './ArticleFooter'
import { ArticleLink } from './ArticleLink'
import { RelatedArticles } from './RelatedArticles'
import classes from './TopicItem.module.css'

import type { EditionTopic } from '../api/types'
import type { ChangeArticle } from '../lib/change'

interface Props {
  topic: EditionTopic
  issuedOn: string
  onChange: ChangeArticle
}

export function TopicItem({ topic, issuedOn, onChange }: Props) {
  const [article, ...others] = topic.articles
  const { errors, open, toggleRead, toggleSaved } = useArticleActions(article, onChange)
  const { section, headline, summary, reason, hasDeepDive } = topic
  const { read } = article

  return (
    <article tabIndex={-1} data-reading-item>
      <div className={`${classes.body} ${classes[section]}`} data-read={read || undefined}>
        <Title order={3} className={classes.headline}>
          <ArticleLink url={article.url} stretched onOpen={open}>
            {headline}
          </ArticleLink>
        </Title>
        {section !== 'brief' && (
          <div className={classes.eyecatch}>
            <ArticleEyecatch article={article} faded={read} />
          </div>
        )}
        <div className={classes.text}>
          {summary !== null && <div className={classes.summary}>{summary}</div>}
          {reason !== null && (
            <div className={classes.reason}>
              <VisuallyHidden>重要と見た理由: </VisuallyHidden>
              {reason}
            </div>
          )}
          {hasDeepDive && (
            <LinkButton
              href={deepDivePath(issuedOn, topic.id)}
              variant='light'
              size='xs'
              aria-label={`深掘りを読む: ${headline}`}
              className={classes.deepDive}
            >
              深掘りを読む
            </LinkButton>
          )}
          {others.length > 0 && (
            <RelatedArticles headline={headline} articles={others} onChange={onChange} />
          )}
          <ArticleFooter
            title={headline}
            article={article}
            labeled
            onToggleRead={toggleRead}
            onToggleSaved={toggleSaved}
          />
        </div>
      </div>
      <ActionErrors errors={errors} />
    </article>
  )
}
