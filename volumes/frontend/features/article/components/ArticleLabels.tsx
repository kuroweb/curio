import { KIND_LABELS } from '../lib/kind'

import classes from './ArticleLabels.module.css'

import type { Article } from '../api/types'

interface Props {
  article: Article
}

export function ArticleLabels({ article }: Props) {
  const { kind, fields } = article
  if (kind === null && fields.length === 0) return null

  return (
    <span className={classes.labels}>
      {kind !== null && <span className={classes.kind}>{KIND_LABELS[kind]}</span>}
      {fields.map((field) => (
        <span key={field.id} className={classes.field}>
          {field.name}
        </span>
      ))}
    </span>
  )
}
