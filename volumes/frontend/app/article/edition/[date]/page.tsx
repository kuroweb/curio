import { notFound } from 'next/navigation'

import { PastEditionPanel } from '@/features/article/components/PastEditionPanel'
import { formatDay } from '@/lib/format'

import type { Metadata } from 'next'

function isDate(date: string): boolean {
  return /^\d{4}-\d{2}-\d{2}$/.test(date) && !Number.isNaN(Date.parse(date))
}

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
