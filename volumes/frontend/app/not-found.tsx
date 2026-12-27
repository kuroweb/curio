import { LinkButton } from '@/components/ui/LinkButton'
import { Notice } from '@/components/ui/Notice'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: 'ページが見つかりません' }

export default function NotFound() {
  return (
    <Notice
      headingLevel={1}
      title='ページが見つかりません'
      description='URL が間違っているか、ページがなくなっています。'
    >
      <LinkButton href='/'>「今日」へ戻る</LinkButton>
    </Notice>
  )
}
