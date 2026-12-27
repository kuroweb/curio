import { useState } from 'react'
import type { SyntheticEvent } from 'react'

import { Modal, UnstyledButton } from '@mantine/core'
import { useDisclosure } from '@mantine/hooks'

import classes from './ArticleImage.module.css'

import type { BodyImage } from '../lib/body'

// 幅も高さもこれより小さい画像は、アイコン、投稿者の写真、計測用の画像である。
const MIN_SIZE = 150

export function ArticleImage({ image }: { image: BodyImage }) {
  const [hidden, setHidden] = useState(false)
  const [opened, { open, close }] = useDisclosure(false)

  if (hidden) return null

  const hideIfSmall = ({ currentTarget }: SyntheticEvent<HTMLImageElement>) => {
    const size = Math.max(currentTarget.naturalWidth, currentTarget.naturalHeight)
    // 大きさを書いていない SVG では、0 になるブラウザがある。
    if (size > 0 && size < MIN_SIZE) setHidden(true)
  }

  return (
    <figure className={classes.figure}>
      <UnstyledButton
        className={classes.button}
        aria-label={['画像を大きく表示', image.alt].filter(Boolean).join(': ')}
        onClick={open}
      >
        <img
          className={classes.image}
          src={image.url}
          alt={image.alt}
          width={image.width}
          height={image.height}
          loading='lazy'
          decoding='async'
          // ほかのサイトからの読み込みを、参照元を見て断る配信元がある。
          referrerPolicy='no-referrer'
          onLoad={hideIfSmall}
          onError={() => setHidden(true)}
        />
      </UnstyledButton>
      {image.caption && <figcaption>{image.caption}</figcaption>}
      <Modal
        opened={opened}
        onClose={close}
        fullScreen
        title='画像'
        closeButtonProps={{ 'aria-label': '閉じる' }}
      >
        <div className={classes.large}>
          <img
            className={classes.largeImage}
            src={image.url}
            alt={image.alt}
            referrerPolicy='no-referrer'
          />
        </div>
      </Modal>
    </figure>
  )
}
