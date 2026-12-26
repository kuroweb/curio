import { Suspense } from 'react'

import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { PageHeader } from '@/components/ui/PageHeader'
import { ArticleBrowser } from '@/features/article/components/ArticleBrowser'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: 'すべての記事' }

export default function Page() {
  return (
    <>
      <PageHeader title='すべての記事' />
      <Suspense fallback={<ListSkeleton />}>
        <ArticleBrowser />
      </Suspense>
    </>
  )
}
