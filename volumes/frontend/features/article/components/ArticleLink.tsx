'use client'

import type { ReactNode } from 'react'

import Link from 'next/link'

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
  // 既読の記録は、開いた先の画面がする。
  const showAsRead = () => onChange(article.id, { read: true })

  return (
    <Link
      href={articlePath(article.id)}
      prefetch={false}
      data-reading-link={stretched || undefined}
      className={`${classes.link} ${stretched ? classes.stretched : ''}`}
      onClick={showAsRead}
      onAuxClick={(event) => {
        if (event.button === 1) showAsRead()
      }}
    >
      {children}
    </Link>
  )
}
