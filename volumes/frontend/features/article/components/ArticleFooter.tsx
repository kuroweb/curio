import { ActionIcon } from '@mantine/core'

import { SavedIcon } from '@/components/ui/icons'

import classes from './ArticleFooter.module.css'
import { ArticleLabels } from './ArticleLabels'
import { ArticleOrigin } from './ArticleOrigin'
import { ReadIcon } from './ReadIcon'

import type { Article } from '../api/types'

interface Props {
  title: string
  article: Article
  labeled: boolean
  withTime?: boolean
  onToggleRead: () => void
  onToggleSaved: () => void
}

export function ArticleFooter({
  title,
  article,
  labeled,
  withTime = false,
  onToggleRead,
  onToggleSaved,
}: Props) {
  const { read, saved } = article
  const readLabel = read ? '未読に戻す' : '既読にする'
  const saveLabel = saved ? '「あとで読む」から外す' : 'あとで読む'

  return (
    <div className={classes.footer}>
      <div className={classes.meta}>
        {labeled && <ArticleLabels article={article} />}
        <ArticleOrigin article={article} withTime={withTime} />
      </div>
      <div className={classes.actions}>
        <ActionIcon
          variant='subtle'
          color='gray'
          className={classes.action}
          data-active={saved || undefined}
          data-reading-save
          title={saveLabel}
          aria-label={`${saveLabel}: ${title}`}
          onClick={onToggleSaved}
        >
          <SavedIcon filled={saved} />
        </ActionIcon>
        <ActionIcon
          variant='subtle'
          color='gray'
          className={classes.action}
          data-active={read || undefined}
          data-reading-read
          title={readLabel}
          aria-label={`${readLabel}: ${title}`}
          onClick={onToggleRead}
        >
          <ReadIcon filled={read} />
        </ActionIcon>
      </div>
    </div>
  )
}
