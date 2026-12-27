import { notFound } from 'next/navigation'

import { ArticleDetailPanel } from '@/features/article/components/ArticleDetailPanel'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: '記事' }

export default async function Page({ params }: PageProps<'/article/[id]'>) {
  const { id } = await params
  if (!/^\d{1,18}$/.test(id)) notFound()

  return <ArticleDetailPanel key={id} id={id} />
}
