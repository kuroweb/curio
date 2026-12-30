import classes from './ArticleLabels.module.css'

import type { Article } from '../api/types'

interface Props {
  article: Article
}

export function ArticleLabels({ article }: Props) {
  const { fields } = article
  if (fields.length === 0) return null

  return (
    <span className={classes.labels}>
      {fields.map((field) => (
        <span key={field.id} className={classes.field}>
          {field.name}
        </span>
      ))}
    </span>
  )
}
