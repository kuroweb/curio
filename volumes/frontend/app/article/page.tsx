import { Suspense } from 'react'

import { Box, Title, VisuallyHidden } from '@mantine/core'

import { PageHeader } from '@/components/ui/PageHeader'
import { ArticleBrowser } from '@/features/article/components/ArticleBrowser'
import { ArticleListSkeleton } from '@/features/article/components/ArticleListSkeleton'
import { ARTICLE_LIST_WIDTH } from '@/features/article/lib/listWidth'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: 'すべての記事' }

export default function Page() {
  return (
    <Box maw={ARTICLE_LIST_WIDTH}>
      {/* 狭い画面では、検索と絞り込みの行を一番上に置くので、題名は読み上げにだけ残す。 */}
      <Box visibleFrom='sm'>
        <PageHeader title='すべての記事' />
      </Box>
      <VisuallyHidden hiddenFrom='sm'>
        <Title>すべての記事</Title>
      </VisuallyHidden>
      <Suspense fallback={<ArticleListSkeleton />}>
        <ArticleBrowser />
      </Suspense>
    </Box>
  )
}
