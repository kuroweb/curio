import { Suspense } from 'react'

import { Box } from '@mantine/core'

import { PageHeader } from '@/components/ui/PageHeader'
import { ArticleBrowser } from '@/features/article/components/ArticleBrowser'
import { ArticleListSkeleton } from '@/features/article/components/ArticleListSkeleton'
import { ARTICLE_LIST_WIDTH } from '@/features/article/lib/listWidth'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: 'すべての記事' }

export default function Page() {
  return (
    <Box maw={ARTICLE_LIST_WIDTH}>
      <PageHeader title='すべての記事' />
      <Suspense fallback={<ArticleListSkeleton />}>
        <ArticleBrowser />
      </Suspense>
    </Box>
  )
}
