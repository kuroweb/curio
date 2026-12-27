import Link from 'next/link'

import type { Article } from '../api/types'

interface Props {
  articles: Article[]
}

export function ReadingProgress({ articles }: Props) {
  const total = articles.length
  const readCount = articles.filter((article) => article.read).length
  const remaining = total - readCount

  return (
    <div className='mb-6'>
      <div className='mb-2 flex items-baseline justify-between gap-4'>
        <p role='status' className='font-semibold'>
          {remaining === 0 ? '今日の分を読み終わりました' : `残り ${remaining}件`}
        </p>
        <p className='text-sm text-base-content/75 tabular-nums'>
          {total}件中 {readCount}件が既読
        </p>
      </div>
      <progress
        className='progress block h-1.5 progress-primary'
        value={readCount}
        max={total}
        aria-label='今日の分の進み具合'
      />
      {remaining === 0 && (
        <p className='mt-3 text-sm text-base-content/75'>
          続けて読むなら、
          <Link href='/article?unread=true' className='link'>
            ほかの未読の記事
          </Link>
          へ。
        </p>
      )}
    </div>
  )
}
