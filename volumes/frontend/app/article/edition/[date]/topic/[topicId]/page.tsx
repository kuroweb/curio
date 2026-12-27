import { notFound } from 'next/navigation'

import { DeepDivePanel } from '@/features/article/components/DeepDivePanel'
import { formatDay, isDate } from '@/lib/format'

import type { Metadata } from 'next'

type Props = PageProps<'/article/edition/[date]/topic/[topicId]'>

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { date } = await params
  return { title: isDate(date) ? `${formatDay(date)}の話題` : '話題' }
}

export default async function Page({ params }: Props) {
  const { date, topicId } = await params
  if (!isDate(date) || !/^\d{1,18}$/.test(topicId)) notFound()

  return <DeepDivePanel key={`${date}/${topicId}`} date={date} topicId={topicId} />
}
