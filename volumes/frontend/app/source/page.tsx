import Link from 'next/link'

import { PageHeader } from '@/components/ui/PageHeader'
import { SourceList } from '@/features/source/components/SourceList'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: '情報源' }

export default function Page() {
  return (
    <>
      <PageHeader title='情報源'>
        <Link href='/source/new' className='btn btn-primary btn-sm'>
          情報源を登録する
        </Link>
      </PageHeader>
      <SourceList />
    </>
  )
}
