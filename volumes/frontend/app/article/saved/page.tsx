import { Box } from '@mantine/core'

import { PageHeader } from '@/components/ui/PageHeader'
import { SavedArticles } from '@/features/article/components/SavedArticles'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: 'あとで読む' }

export default function Page() {
  return (
    // 要点の行の長さ（644px）と、画像までの間（32px）と、画像（176px）の合計。広げると、文章と画像が離れる。
    <Box maw={852}>
      <PageHeader title='あとで読む' />
      <SavedArticles />
    </Box>
  )
}
