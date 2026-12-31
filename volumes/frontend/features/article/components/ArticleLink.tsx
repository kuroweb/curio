'use client'

import type { ReactNode } from 'react'

import Link from 'next/link'

import { recordOpenedPath } from '@/lib/returnPosition'

import { rememberChange } from '../lib/change'
import { articlePath } from '../lib/path'
import { recordReadingOrder } from '../lib/readingOrder'

import classes from './ArticleLink.module.css'

import type { Article, EditionTopic } from '../api/types'
import type { ChangeArticle } from '../lib/change'

interface Props {
  article: Article
  stretched?: boolean
  replace?: boolean
  readingOrder?: EditionTopic[]
  onChange: ChangeArticle
  children: ReactNode
}

export function ArticleLink({
  article,
  stretched = false,
  replace = false,
  readingOrder = [],
  onChange,
  children,
}: Props) {
  const path = articlePath(article.id)
  // 既読の記録は、開いた先の画面がする。
  const showAsRead = () => {
    const change = { read: true }
    rememberChange(article.id, change)
    onChange(article.id, change)
  }

  return (
    <Link
      href={path}
      replace={replace}
      prefetch={false}
      data-reading-link={stretched || undefined}
      className={`${classes.link} ${stretched ? classes.stretched : ''}`}
      onClick={(event) => {
        // 同じタブで開くときに変えると、画面が移る前に題名が動いて見える。戻ったときに既読で出す。
        if (event.metaKey || event.ctrlKey || event.shiftKey) {
          showAsRead()
          return
        }
        recordOpenedPath(path)
        recordReadingOrder(readingOrder)
      }}
      onAuxClick={(event) => {
        if (event.button === 1) showAsRead()
      }}
    >
      {children}
    </Link>
  )
}
