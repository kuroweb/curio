import { PageHeader } from '@/components/ui/PageHeader'
import { EditionArchive } from '@/features/article/components/EditionArchive'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: '過去の紙面' }

export default function Page() {
  return (
    <>
      <PageHeader title='過去の紙面' />
      <EditionArchive />
    </>
  )
}
