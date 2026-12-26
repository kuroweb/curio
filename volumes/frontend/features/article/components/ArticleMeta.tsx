import { formatDate, formatDateTime } from '@/lib/format'

import type { Article } from '../api/types'

interface Props {
  article: Article
  className: string
}

export function ArticleMeta({ article, className }: Props) {
  const { postedAt, publishedAt, read, sources } = article

  return (
    <p
      className={`flex flex-wrap gap-x-3 gap-y-0.5 text-sm ${read ? '' : 'text-base-content/75'} ${className}`}
    >
      <span className='wrap-anywhere'>{sources.map((source) => source.name).join('、')}</span>
      <time dateTime={postedAt} title={formatDateTime(postedAt)}>
        {publishedAt === postedAt ? formatDate(postedAt) : `${formatDate(postedAt)}に取得`}
      </time>
    </p>
  )
}
