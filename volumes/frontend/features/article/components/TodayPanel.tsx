'use client'

import { Group, Text } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { LinkButton } from '@/components/ui/LinkButton'
import { PageHeader } from '@/components/ui/PageHeader'
import { formatDay } from '@/lib/format'

import { fetchLatestEdition } from '../api/editions'
import { useEdition } from '../hooks/useEdition'
import { ARTICLE_PATH } from '../lib/path'

import { EditionContent } from './EditionContent'
import { EditionNavigation } from './EditionNavigation'
import { EditionSkeleton } from './EditionSkeleton'
import { NoArticles } from './NoArticles'

function NoTopics({ title }: { title: string }) {
  return (
    <NoArticles title={title}>
      <LinkButton href={ARTICLE_PATH}>すべての記事を見る</LinkButton>
    </NoArticles>
  )
}

export function TodayPanel() {
  const { data, error, refresh, changeArticle } = useEdition(fetchLatestEdition)
  const edition = data?.edition

  return (
    <>
      <PageHeader title='今日'>
        {edition && (
          <Group gap='md'>
            <Text component='time' dateTime={edition.issuedOn} c='dimmed'>
              {formatDay(edition.issuedOn)}
            </Text>
            <EditionNavigation edition={edition} label='前後の紙面' />
          </Group>
        )}
      </PageHeader>
      {error !== null && (
        <ErrorAlert message={`紙面を読み込めません: ${error}`} onRetry={() => void refresh()} />
      )}
      {data === null && error === null && <EditionSkeleton />}
      {data && !edition && <NoTopics title='紙面はまだありません' />}
      {edition && (
        <EditionContent
          edition={edition}
          noTopics={<NoTopics title='この日の話題はありません' />}
          onChange={changeArticle}
        />
      )}
    </>
  )
}
