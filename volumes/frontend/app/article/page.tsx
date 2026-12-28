import { Suspense } from 'react'

import { Box } from '@mantine/core'

import { PageHeader } from '@/components/ui/PageHeader'
import { ArticleBrowser } from '@/features/article/components/ArticleBrowser'
import { ArticleListSkeleton } from '@/features/article/components/ArticleListSkeleton'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: 'すべての記事' }

export default function Page() {
  return (
    // 要点の行の長さ（644px）と、画像までの間（32px）と、画像（176px）の合計。広げると、文章と画像が離れる。
    <Box maw={852}>
      <PageHeader title='すべての記事' />
      <Suspense fallback={<ArticleListSkeleton />}>
        <ArticleBrowser />
      </Suspense>
    </Box>
  )
}
