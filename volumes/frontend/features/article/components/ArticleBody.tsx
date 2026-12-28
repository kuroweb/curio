import { memo, useMemo } from 'react'

import classes from './ArticleBody.module.css'
import { bodyElements } from './bodyElements'

export const ArticleBody = memo(function ArticleBody({ html }: { html: string }) {
  const elements = useMemo(() => bodyElements(html), [html])

  return (
    <div className={classes.body} data-article-body>
      {elements}
    </div>
  )
})
