import { formatDate, formatDateTime } from '@/lib/format'

import classes from './ArticleOrigin.module.css'

import type { Article } from '../api/types'

export function ArticleOrigin({ article }: { article: Article }) {
  const { postedAt, publishedAt, sources } = article
  const sourceNames = sources.map((source) => source.name).join('、')

  return (
    <span className={classes.origin}>
      <span title={sourceNames} className={classes.sources}>
        {sourceNames}
      </span>
      <time dateTime={postedAt} title={formatDateTime(postedAt)} className={classes.date}>
        {publishedAt === postedAt ? formatDate(postedAt) : `${formatDate(postedAt)}に取得`}
      </time>
    </span>
  )
}
