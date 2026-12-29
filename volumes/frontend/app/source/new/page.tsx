import { LinkButton } from '@/components/ui/LinkButton'
import { PageHeader } from '@/components/ui/PageHeader'
import { SourceForm } from '@/features/source/components/SourceForm'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: '情報源の登録' }

export default function Page() {
  return (
    <>
      <PageHeader title='情報源の登録'>
        <LinkButton href='/source/import' variant='default'>
          OPML から取り込む
        </LinkButton>
      </PageHeader>
      <SourceForm />
    </>
  )
}
