'use client'

import { useRef, useState } from 'react'

import { createReaction } from '@/features/feedback/api/reactions'
import type { ReactionKind } from '@/features/feedback/api/types'
import { errorMessage, formatDate, formatDateTime } from '@/lib/format'

import type { Article } from '../api/types'

interface Props {
  article: Article
  onReadChange: (id: number, read: boolean) => void
}

function isWebUrl(url: string): boolean {
  return /^https?:\/\//i.test(url)
}

export function ArticleItem({ article, onReadChange }: Props) {
  const [error, setError] = useState<string | null>(null)
  const savingRef = useRef(false)
  const { id, title, url, read, postedAt, excerpt, thumbnailUrl } = article

  const react = async (kind: ReactionKind) => {
    savingRef.current = true
    setError(null)
    onReadChange(id, kind !== 'unread')
    try {
      await createReaction({ articleId: id, kind })
      onReadChange(id, kind !== 'unread')
    } catch (error) {
      onReadChange(id, read)
      setError(errorMessage(error))
    } finally {
      savingRef.current = false
    }
  }

  const toggle = () => {
    if (!savingRef.current) void react(read ? 'unread' : 'read')
  }

  const toggleLabel = read ? '未読に戻す' : '既読にする'
  const titleClass = read ? '' : 'font-semibold'

  return (
    <li id={`article-${id}`} tabIndex={-1} className='py-3'>
      <div
        className={`relative flex items-start gap-3 sm:gap-4 ${read ? 'text-base-content/62 dark:text-base-content/55' : ''}`}
      >
        <div className='min-w-0 flex-1'>
          {url !== null && isWebUrl(url) ? (
            <a
              href={url}
              target='_blank'
              rel='noopener noreferrer'
              className={`leading-snug wrap-anywhere underline-offset-4 hover:underline ${titleClass}`}
              onClick={() => void react('opened')}
              onAuxClick={(event) => {
                if (event.button === 1) void react('opened')
              }}
            >
              {title}
              <span className='sr-only'>（新しいタブで開く）</span>
            </a>
          ) : (
            <span className={`leading-snug wrap-anywhere ${titleClass}`}>{title}</span>
          )}
          {excerpt !== null && (
            <p
              className={`mt-1.5 line-clamp-3 text-sm leading-relaxed wrap-anywhere ${read ? '' : 'text-base-content/85'}`}
            >
              {excerpt}
            </p>
          )}
          <p
            className={`flex flex-wrap gap-x-3 gap-y-0.5 text-sm ${excerpt === null ? 'mt-3' : 'mt-1.5'} ${thumbnailUrl === null ? 'pr-20' : ''} ${read ? '' : 'text-base-content/75'}`}
          >
            <span className='wrap-anywhere'>
              {article.sources.map((source) => source.name).join('、')}
            </span>
            <time dateTime={postedAt} title={formatDateTime(postedAt)}>
              {article.publishedAt === postedAt
                ? formatDate(postedAt)
                : `${formatDate(postedAt)}に取得`}
            </time>
          </p>
        </div>
        {thumbnailUrl !== null && (
          <img
            src={thumbnailUrl}
            alt=''
            width={352}
            height={198}
            loading='lazy'
            className={`mt-1 mb-7 aspect-video w-26 shrink-0 rounded-field bg-base-200 object-cover sm:w-36 ${read ? 'opacity-40 grayscale' : ''}`}
          />
        )}
        <button
          type='button'
          className={`absolute -right-2 -bottom-3 h-11 w-22 cursor-pointer px-2 text-right text-sm underline underline-offset-4 hover:text-base-content ${read ? '' : 'text-base-content/75'}`}
          aria-label={`${toggleLabel}: ${title}`}
          onClick={toggle}
        >
          {toggleLabel}
        </button>
      </div>
      {error !== null && (
        <p role='alert' className='mt-1 text-sm text-error'>
          既読の状態を保存できませんでした: {error}
        </p>
      )}
    </li>
  )
}
