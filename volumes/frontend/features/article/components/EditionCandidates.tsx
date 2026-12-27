import { Stack, Text, Title } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { formatDay } from '@/lib/format'

import { ArticleItem } from './ArticleItem'
import { ArticleListSkeleton } from './ArticleListSkeleton'
import classes from './ArticlePages.module.css'

import type { EditionCandidatesState } from '../hooks/useEditionCandidates'
import type { ChangeArticle } from '../lib/change'

interface Props {
  date: string
  state: EditionCandidatesState
  onChange: ChangeArticle
}

export function EditionCandidates({ date, state, onChange }: Props) {
  if (state.phase === 'idle') return null
  if (state.phase === 'loading') return <ArticleListSkeleton />
  if (state.phase === 'failed') {
    return <ErrorAlert message={`候補の記事を読み込めません: ${state.message}`} />
  }

  const { articles, omittedCount } = state.candidates
  const heading = `${formatDay(date)}の候補の記事`

  return (
    <Stack gap='xs'>
      <Title order={3}>{heading}</Title>
      <Text size='sm' role='status'>
        {articles.length === 0 ? '候補の記事はありません' : `${articles.length}件`}
        {omittedCount > 0 && `（ほかに、多すぎて外した記事が${omittedCount}件）`}
      </Text>
      {articles.length > 0 && (
        <ul aria-label={heading} className={classes.list}>
          {articles.map((article) => (
            <ArticleItem key={article.id} article={article} layout='title' onChange={onChange} />
          ))}
        </ul>
      )}
    </Stack>
  )
}
