import { notFound } from 'next/navigation'

import { PastEditionPanel } from '@/features/article/components/PastEditionPanel'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: '過去の紙面' }

export default async function Page({ params }: PageProps<'/article/edition/[date]'>) {
  const { date } = await params
  if (!/^\d{4}-\d{2}-\d{2}$/.test(date) || Number.isNaN(Date.parse(date))) notFound()

  return <PastEditionPanel key={date} date={date} />
}
