import { LinkButton } from '@/components/ui/LinkButton'
import { PageHeader } from '@/components/ui/PageHeader'
import { ExcludedSites } from '@/features/source/components/ExcludedSites'
import { SourceList } from '@/features/source/components/SourceList'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: '情報源' }

export default function Page() {
  return (
    <>
      <PageHeader title='情報源'>
        <LinkButton href='/source/new'>情報源を登録する</LinkButton>
      </PageHeader>
      <SourceList />
      <ExcludedSites />
    </>
  )
}
