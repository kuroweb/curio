import { useState } from 'react'

import { Text } from '@mantine/core'

import classes from './ArticleEyecatch.module.css'

import type { Article } from '../api/types'

const TILE_CLASSES = [
  classes.tile1,
  classes.tile2,
  classes.tile3,
  classes.tile4,
  classes.tile5,
  classes.tile6,
]

interface Props {
  article: Article
  faded?: boolean
  imageOnly?: boolean
}

export function ArticleEyecatch({ article, faded = false, imageOnly = false }: Props) {
  const [failed, setFailed] = useState(false)
  const { thumbnailUrl } = article
  const source = article.sources[0]

  if (thumbnailUrl !== null && !failed) {
    return (
      <img
        src={thumbnailUrl}
        alt=''
        width={352}
        height={198}
        loading='lazy'
        data-faded={faded || undefined}
        className={`${classes.eyecatch} ${classes.image}`}
        onError={() => setFailed(true)}
      />
    )
  }

  if (imageOnly) return null

  return (
    <div
      aria-hidden='true'
      data-faded={faded || undefined}
      className={`${classes.eyecatch} ${classes.tile} ${TILE_CLASSES[source.id % TILE_CLASSES.length]}`}
    >
      <Text span inherit lineClamp={2} style={{ overflowWrap: 'anywhere' }}>
        {source.name}
      </Text>
    </div>
  )
}
