import { Text } from '@mantine/core'

import { articleTitle } from '../lib/title'

import { MarkedText } from './MarkedText'

import type { Article } from '../api/types'

interface Props {
  article: Article
  query?: string
}

export function OriginalTitle({ article, query = '' }: Props) {
  if (articleTitle(article) === article.title) return null

  return (
    <Text size='xs' c='dimmed' lineClamp={2} style={{ overflowWrap: 'anywhere' }}>
      <MarkedText query={query}>{article.title}</MarkedText>
    </Text>
  )
}
