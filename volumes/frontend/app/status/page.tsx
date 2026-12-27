import { PageHeader } from '@/components/ui/PageHeader'
import { EditionRecomposePanel } from '@/features/article/components/EditionRecomposePanel'
import { StatusPanel } from '@/features/status/components/StatusPanel'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: '稼働状況' }

export default function Page() {
  return (
    <>
      <PageHeader title='稼働状況' />
      <StatusPanel />
      <EditionRecomposePanel />
    </>
  )
}
