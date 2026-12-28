import { Box } from '@mantine/core'

import { PageHeader } from '@/components/ui/PageHeader'
import { SavedArticles } from '@/features/article/components/SavedArticles'
import { ARTICLE_LIST_WIDTH } from '@/features/article/lib/listWidth'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: 'あとで読む' }

export default function Page() {
  return (
    <Box maw={ARTICLE_LIST_WIDTH}>
      <PageHeader title='あとで読む' />
      <SavedArticles />
    </Box>
  )
}
