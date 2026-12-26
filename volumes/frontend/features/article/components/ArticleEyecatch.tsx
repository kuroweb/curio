import { useState } from 'react'

import type { Article } from '../api/types'

const TILE_COLORS = [
  'bg-(--color-source-tile-1) text-(--color-source-tile-1-content)',
  'bg-(--color-source-tile-2) text-(--color-source-tile-2-content)',
  'bg-(--color-source-tile-3) text-(--color-source-tile-3-content)',
  'bg-(--color-source-tile-4) text-(--color-source-tile-4-content)',
  'bg-(--color-source-tile-5) text-(--color-source-tile-5-content)',
  'bg-(--color-source-tile-6) text-(--color-source-tile-6-content)',
]

interface Props {
  article: Article
}

export function ArticleEyecatch({ article }: Props) {
  const [failed, setFailed] = useState(false)
  const { read, thumbnailUrl } = article
  const source = article.sources[0]
  const className = `mt-1 mb-7 aspect-video w-26 shrink-0 rounded-field sm:w-36 ${read ? 'opacity-40 grayscale' : ''}`

  if (thumbnailUrl !== null && !failed) {
    return (
      <img
        src={thumbnailUrl}
        alt=''
        width={352}
        height={198}
        loading='lazy'
        className={`bg-base-200 object-cover ${className}`}
        onError={() => setFailed(true)}
      />
    )
  }

  return (
    <div
      aria-hidden='true'
      className={`flex items-center justify-center px-2 text-center text-xs font-semibold sm:text-sm ${TILE_COLORS[source.id % TILE_COLORS.length]} ${className}`}
    >
      <span className='line-clamp-2 text-balance wrap-anywhere'>{source.name}</span>
    </div>
  )
}
