import { notFound } from 'next/navigation'

import { PageHeader } from '@/components/ui/PageHeader'
import { SourceEditor } from '@/features/source/components/SourceEditor'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: '情報源の変更' }

export default async function Page({ params }: PageProps<'/source/[id]'>) {
  const { id } = await params
  if (!/^\d+$/.test(id)) notFound()

  return (
    <>
      <PageHeader title='情報源の変更' />
      <SourceEditor id={Number(id)} />
    </>
  )
}
