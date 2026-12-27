import { PageHeader } from '@/components/ui/PageHeader'
import { EditionArchive } from '@/features/article/components/EditionArchive'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: '紙面一覧' }

export default function Page() {
  return (
    <>
      <PageHeader title='紙面一覧' />
      <EditionArchive />
    </>
  )
}
