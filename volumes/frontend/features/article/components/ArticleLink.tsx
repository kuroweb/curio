import type { ReactNode } from 'react'

import { VisuallyHidden } from '@mantine/core'

import classes from './ArticleLink.module.css'

interface Props {
  url: string | null
  stretched?: boolean
  onOpen: () => void
  children: ReactNode
}

function isWebUrl(url: string): boolean {
  return /^https?:\/\//i.test(url)
}

export function ArticleLink({ url, stretched = false, onOpen, children }: Props) {
  if (url === null || !isWebUrl(url)) return <span className={classes.link}>{children}</span>

  return (
    <a
      href={url}
      target='_blank'
      rel='noopener noreferrer'
      data-reading-link={stretched || undefined}
      className={`${classes.link} ${stretched ? classes.stretched : ''}`}
      onClick={onOpen}
      onAuxClick={(event) => {
        if (event.button === 1) onOpen()
      }}
    >
      {children}
      <VisuallyHidden>（新しいタブで開く）</VisuallyHidden>
    </a>
  )
}
