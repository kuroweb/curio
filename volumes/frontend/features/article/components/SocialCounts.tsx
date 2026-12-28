import { VisuallyHidden } from '@mantine/core'

import { formatCount } from '@/lib/format'

import { SOCIAL_COUNT_LABELS } from '../lib/socialCount'

import classes from './SocialCounts.module.css'

import type { Article } from '../api/types'

interface Props {
  article: Article
}

export function SocialCounts({ article }: Props) {
  const counts = article.socialCounts.filter(({ count }) => count > 0)
  if (counts.length === 0) return null

  return (
    <span className={classes.counts}>
      {counts.map(({ kind, count }) => {
        const { service, name } = SOCIAL_COUNT_LABELS[kind]
        return (
          <span key={kind} title={name} className={classes.count}>
            <VisuallyHidden>{name}: </VisuallyHidden>
            <span aria-hidden className={classes.service}>
              {service}
            </span>
            <span className={classes.number}>{formatCount(count)}</span>
          </span>
        )
      })}
    </span>
  )
}
