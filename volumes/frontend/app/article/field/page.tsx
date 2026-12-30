import { PageHeader } from '@/components/ui/PageHeader'
import { FieldManager } from '@/features/article/components/FieldManager'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: '記事のタグ' }

export default function Page() {
  return (
    <>
      <PageHeader title='記事のタグ' />
      <FieldManager />
    </>
  )
}
