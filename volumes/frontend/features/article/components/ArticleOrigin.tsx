import { formatDate, formatDateTime, formatTime } from '@/lib/format'

import { hasTime } from '../lib/day'

import classes from './ArticleOrigin.module.css'
import { SocialCounts } from './SocialCounts'

import type { Article } from '../api/types'

export type DateFormat = 'date' | 'dateTime' | 'time'

const FORMATTERS = { date: formatDate, dateTime: formatDateTime, time: formatTime }

interface Props {
  article: Article
  dateFormat?: DateFormat
}

export function ArticleOrigin({ article, dateFormat = 'date' }: Props) {
  const { postedAt, publishedAt, sources } = article
  const date = FORMATTERS[dateFormat](postedAt)
  const dated = dateFormat !== 'time' || hasTime(postedAt)
  const sourceNames = sources.map((source) => source.name).join('、')

  return (
    <span className={classes.origin}>
      <span className={classes.published}>
        <span title={sourceNames} className={classes.sources}>
          {sourceNames}
        </span>
        {dated && (
          <time dateTime={postedAt} title={formatDateTime(postedAt)} className={classes.date}>
            {publishedAt === postedAt ? date : `${date}に取得`}
          </time>
        )}
      </span>
      <SocialCounts article={article} />
    </span>
  )
}
