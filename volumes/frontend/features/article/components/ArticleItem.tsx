'use client'

import { useRef, useState } from 'react'

import { ReadIcon, UnreadIcon } from '@/components/ui/icons'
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
  const { id, title, url, read, postedAt } = article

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
  const titleClass = read ? 'text-base-content/70' : 'font-semibold'

  return (
    <li id={`article-${id}`} tabIndex={-1} className='py-3'>
      <div className='flex items-start gap-2'>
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
          <p className='mt-1.5 flex flex-wrap gap-x-3 gap-y-0.5 text-sm text-base-content/75'>
            <span className='wrap-anywhere'>
              {article.sources.map((source) => source.name).join('、')}
            </span>
            <time dateTime={postedAt} title={formatDateTime(postedAt)}>
              {article.publishedAt === postedAt
                ? formatDate(postedAt)
                : `${formatDate(postedAt)}に取得`}
            </time>
            {read && <span>既読</span>}
          </p>
        </div>
        <button
          type='button'
          className={`btn -mt-2 -mr-2.5 btn-square btn-ghost ${read ? 'text-primary' : 'text-base-content/70'}`}
          aria-label={`${toggleLabel}: ${title}`}
          title={toggleLabel}
          onClick={toggle}
        >
          {read ? <ReadIcon /> : <UnreadIcon />}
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
