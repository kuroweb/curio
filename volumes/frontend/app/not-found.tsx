import Link from 'next/link'

import { Notice } from '@/components/ui/Notice'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: 'ページが見つかりません' }

export default function NotFound() {
  return (
    <Notice
      headingLevel='h1'
      title='ページが見つかりません'
      description='URL が間違っているか、ページがなくなっています。'
    >
      <Link href='/' className='btn btn-primary'>
        今日の記事へ戻る
      </Link>
    </Notice>
  )
}
