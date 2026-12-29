import { PageHeader } from '@/components/ui/PageHeader'
import { OpmlImportForm } from '@/features/source/components/OpmlImportForm'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: 'OPML の取り込み' }

export default function Page() {
  return (
    <>
      <PageHeader title='OPML の取り込み' />
      <OpmlImportForm />
    </>
  )
}
