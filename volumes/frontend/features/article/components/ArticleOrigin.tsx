import { formatDate, formatDateTime } from '@/lib/format'

import classes from './ArticleOrigin.module.css'

import type { Article } from '../api/types'

interface Props {
  article: Article
  withTime?: boolean
}

export function ArticleOrigin({ article, withTime = false }: Props) {
  const { postedAt, publishedAt, sources } = article
  const date = withTime ? formatDateTime(postedAt) : formatDate(postedAt)
  const sourceNames = sources.map((source) => source.name).join('、')

  return (
    <span className={classes.origin}>
      <span title={sourceNames} className={classes.sources}>
        {sourceNames}
      </span>
      <time dateTime={postedAt} title={formatDateTime(postedAt)} className={classes.date}>
        {publishedAt === postedAt ? date : `${date}に取得`}
      </time>
    </span>
  )
}
