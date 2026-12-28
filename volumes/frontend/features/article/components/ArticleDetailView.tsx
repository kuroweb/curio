'use client'

import { useEffect, useEffectEvent, useRef } from 'react'

import { Text, Title } from '@mantine/core'
import { useDocumentTitle } from '@mantine/hooks'

import { useArticleActions } from '../hooks/useArticleActions'
import { articleTitle } from '../lib/title'

import { ActionErrors } from './ActionErrors'
import classes from './ArticleDetailView.module.css'
import { ArticleFooter } from './ArticleFooter'
import { ArticleLabels } from './ArticleLabels'
import { DetailedDigest } from './DetailedDigest'
import { Excerpt } from './Excerpt'
import { NextTopic } from './NextTopic'
import { OriginalLink } from './OriginalLink'
import { OriginalTitle } from './OriginalTitle'
import { ReadingKeys } from './ReadingKeys'
import { Summary } from './Summary'
import { TranslatableBody } from './TranslatableBody'

import type { ArticleDetail } from '../api/types'
import type { Translation } from '../hooks/useTranslation'
import type { ChangeArticle } from '../lib/change'

interface Props {
  article: ArticleDetail
  translation: Translation
  onChange: ChangeArticle
}

export function ArticleDetailView({ article, translation, onChange }: Props) {
  const { errors, open, toggleRead, toggleSaved } = useArticleActions(article, onChange)
  const { url, excerpt, body, bodyTruncated } = article
  const title = articleTitle(article)
  const summary = article.digest?.summary ?? null
  useDocumentTitle(`${title} | curio`)

  const openedRef = useRef(false)
  const recordOpened = useEffectEvent(open)
  useEffect(() => {
    if (openedRef.current) return
    openedRef.current = true
    recordOpened()
  }, [])

  return (
    <article data-reading-page>
      <ReadingKeys />
      <header className={classes.header}>
        <ArticleLabels article={article} />
        <Title className={classes.title}>{title}</Title>
        <OriginalTitle article={article} />
        <ArticleFooter
          title={title}
          article={article}
          labeled={false}
          dateFormat='dateTime'
          onToggleRead={toggleRead}
          onToggleSaved={toggleSaved}
        />
        <ActionErrors errors={errors} />
      </header>
      {summary !== null && (
        <div className={classes.summary}>
          <Summary lead>{summary}</Summary>
        </div>
      )}
      {body !== null && (
        <TranslatableBody translation={translation} html={body}>
          <DetailedDigest articleId={article.id} />
        </TranslatableBody>
      )}
      {body === null && excerpt !== null && <Excerpt full>{excerpt}</Excerpt>}
      <footer className={classes.footer}>
        {body === null && (
          <Text size='sm' c='dimmed'>
            この記事の本文は取得できていません
          </Text>
        )}
        {bodyTruncated && (
          <Text size='sm'>長い記事のため、途中まで表示しています。続きは元の記事で読めます</Text>
        )}
        <OriginalLink url={url} />
      </footer>
      <NextTopic articleId={article.id} />
    </article>
  )
}
