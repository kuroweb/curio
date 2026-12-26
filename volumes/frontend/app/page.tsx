import { TodayPanel } from '@/features/article/components/TodayPanel'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: { absolute: '今日 | curio' } }

export default function Page() {
  return <TodayPanel />
}
