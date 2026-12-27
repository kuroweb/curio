import type { ReactNode } from 'react'

interface Props {
  url: string | null
  className: string
  // 押せる範囲を、position を指定した親の全体に広げる。
  stretched?: boolean
  onOpen: () => void
  children: ReactNode
}

const STRETCHED_CLASS =
  'after:absolute after:-inset-x-2 after:inset-y-0 after:z-1 focus-visible:outline-none focus-visible:after:outline-2 focus-visible:after:outline-primary'

function isWebUrl(url: string): boolean {
  return /^https?:\/\//i.test(url)
}

export function ArticleLink({ url, className, stretched = false, onOpen, children }: Props) {
  if (url === null || !isWebUrl(url)) return <span className={className}>{children}</span>

  return (
    <a
      href={url}
      target='_blank'
      rel='noopener noreferrer'
      className={`underline-offset-4 hover:underline ${stretched ? STRETCHED_CLASS : ''} ${className}`}
      onClick={onOpen}
      onAuxClick={(event) => {
        if (event.button === 1) onOpen()
      }}
    >
      {children}
      <span className='sr-only'>（新しいタブで開く）</span>
    </a>
  )
}
