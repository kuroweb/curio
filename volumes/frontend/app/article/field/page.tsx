import { PageHeader } from '@/components/ui/PageHeader'
import { FieldManager } from '@/features/article/components/FieldManager'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: '分野' }

export default function Page() {
  return (
    <>
      <PageHeader title='分野' />
      <FieldManager />
    </>
  )
}
