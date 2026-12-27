'use client'

import type { ReactNode } from 'react'

import Link from 'next/link'

import { recordOpenedPath } from '@/lib/returnPosition'

import { articlePath } from '../lib/path'

import classes from './ArticleLink.module.css'

import type { Article } from '../api/types'
import type { ChangeArticle } from '../lib/change'

interface Props {
  article: Article
  stretched?: boolean
  onChange: ChangeArticle
  children: ReactNode
}

export function ArticleLink({ article, stretched = false, onChange, children }: Props) {
  const path = articlePath(article.id)
  // 既読の記録は、開いた先の画面がする。
  const showAsRead = () => onChange(article.id, { read: true })

  return (
    <Link
      href={path}
      prefetch={false}
      data-reading-link={stretched || undefined}
      className={`${classes.link} ${stretched ? classes.stretched : ''}`}
      onClick={(event) => {
        showAsRead()
        if (!event.metaKey && !event.ctrlKey && !event.shiftKey) recordOpenedPath(path)
      }}
      onAuxClick={(event) => {
        if (event.button === 1) showAsRead()
      }}
    >
      {children}
    </Link>
  )
}
