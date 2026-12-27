'use client'

import { Title } from '@mantine/core'

import { LinkButton } from '@/components/ui/LinkButton'

import { useArticleActions } from '../hooks/useArticleActions'
import { deepDivePath } from '../lib/path'

import { ActionErrors } from './ActionErrors'
import { ArticleEyecatch } from './ArticleEyecatch'
import { ArticleFooter } from './ArticleFooter'
import { ArticleLabels } from './ArticleLabels'
import { ArticleLink } from './ArticleLink'
import { Reason } from './Reason'
import { RelatedArticles } from './RelatedArticles'
import { Summary } from './Summary'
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
  const { errors, toggleRead, toggleSaved } = useArticleActions(article, onChange)
  const { section, headline, summary, reason, hasDeepDive } = topic
  const { read } = article
  const brief = section === 'brief'

  return (
    <article tabIndex={-1} data-reading-item>
      <div className={`${classes.body} ${classes[section]}`} data-read={read || undefined}>
        <div className={classes.heading}>
          {!brief && <ArticleLabels article={article} />}
          <Title order={3} className={classes.headline}>
            <ArticleLink article={article} stretched onChange={onChange}>
              {headline}
            </ArticleLink>
          </Title>
        </div>
        {!brief && (
          <div className={classes.eyecatch}>
            <ArticleEyecatch article={article} faded={read} imageOnly={section === 'front'} />
          </div>
        )}
        <div className={classes.text}>
          {summary !== null && <Summary lead={section === 'front'}>{summary}</Summary>}
          {reason !== null && <Reason>{reason}</Reason>}
          {hasDeepDive && (
            <LinkButton
              href={deepDivePath(issuedOn, topic.id)}
              variant='light'
              size='sm'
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
            labeled={brief}
            onToggleRead={toggleRead}
            onToggleSaved={toggleSaved}
          />
        </div>
      </div>
      <ActionErrors errors={errors} />
    </article>
  )
}
