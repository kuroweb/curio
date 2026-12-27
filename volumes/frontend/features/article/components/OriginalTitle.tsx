import { Text } from '@mantine/core'

import { articleTitle } from '../lib/title'

import type { Article } from '../api/types'

export function OriginalTitle({ article }: { article: Article }) {
  if (articleTitle(article) === article.title) return null

  return (
    <Text size='xs' c='dimmed' lineClamp={2} style={{ overflowWrap: 'anywhere' }}>
      {article.title}
    </Text>
  )
}
