import { notFound } from 'next/navigation'

import { PastEditionPanel } from '@/features/article/components/PastEditionPanel'
import { formatDay, isDate } from '@/lib/format'

import type { Metadata } from 'next'

export async function generateMetadata({
  params,
}: PageProps<'/article/edition/[date]'>): Promise<Metadata> {
  const { date } = await params
  return { title: isDate(date) ? `${formatDay(date)}の紙面` : '紙面' }
}

export default async function Page({ params }: PageProps<'/article/edition/[date]'>) {
  const { date } = await params
  if (!isDate(date)) notFound()

  return <PastEditionPanel key={date} date={date} />
}
