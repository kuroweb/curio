import { useState } from 'react'
import type { ReactNode, SyntheticEvent } from 'react'

import { Modal, UnstyledButton } from '@mantine/core'
import { useDisclosure } from '@mantine/hooks'

import classes from './ArticleImage.module.css'

// 幅も高さもこれより小さい画像は、アイコン、投稿者の写真、計測用の画像である。
const MIN_SIZE = 150

// 大きさを書いていない SVG では、0 になるブラウザがある。
function isSmall(width: number, height: number): boolean {
  const size = Math.max(width, height)
  return size > 0 && size < MIN_SIZE
}

interface Props {
  url: string
  alt: string
  width?: number
  height?: number
  caption: ReactNode
}

export function ArticleImage({ url, alt, width, height, caption }: Props) {
  const [hidden, setHidden] = useState(() => isSmall(width ?? 0, height ?? 0))
  const [opened, { open, close }] = useDisclosure(false)

  if (hidden) return null

  const hideIfSmall = ({ currentTarget }: SyntheticEvent<HTMLImageElement>) => {
    if (isSmall(currentTarget.naturalWidth, currentTarget.naturalHeight)) setHidden(true)
  }

  return (
    <figure>
      <UnstyledButton
        className={classes.button}
        aria-label={['画像を大きく表示', alt].filter(Boolean).join(': ')}
        onClick={open}
      >
        <img
          className={classes.image}
          src={url}
          alt={alt}
          width={width}
          height={height}
          loading='lazy'
          decoding='async'
          // ほかのサイトからの読み込みを、参照元を見て断る配信元がある。
          referrerPolicy='no-referrer'
          onLoad={hideIfSmall}
          onError={() => setHidden(true)}
        />
      </UnstyledButton>
      {caption && <figcaption>{caption}</figcaption>}
      <Modal
        opened={opened}
        onClose={close}
        fullScreen
        title='画像'
        closeButtonProps={{ 'aria-label': '閉じる' }}
      >
        <div className={classes.large}>
          <img className={classes.largeImage} src={url} alt={alt} referrerPolicy='no-referrer' />
        </div>
      </Modal>
    </figure>
  )
}
