import { PageHeader } from '@/components/ui/PageHeader'
import { SavedArticles } from '@/features/article/components/SavedArticles'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: 'あとで読む' }

export default function Page() {
  return (
    <>
      <PageHeader title='あとで読む' />
      <SavedArticles />
    </>
  )
}
