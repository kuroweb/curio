import { useRef, useState } from 'react'

import { createReaction } from '@/features/feedback/api/reactions'
import type { ReactionKind } from '@/features/feedback/api/types'
import { errorMessage } from '@/lib/format'

import { saveArticle, unsaveArticle } from '../api/savedArticles'

import type { Article } from '../api/types'
import type { ChangeArticle } from '../lib/change'

export function useArticleActions({ id, read, saved }: Article, onChange: ChangeArticle) {
  const [readError, setReadError] = useState<string | null>(null)
  const [saveError, setSaveError] = useState<string | null>(null)
  const readingRef = useRef(false)
  const savingRef = useRef(false)

  const react = async (kind: ReactionKind) => {
    const change = { read: kind !== 'unread' }
    readingRef.current = true
    setReadError(null)
    onChange(id, change)
    try {
      await createReaction({ articleId: id, kind })
      onChange(id, change)
    } catch (error) {
      onChange(id, { read })
      setReadError(`既読の状態を保存できませんでした: ${errorMessage(error)}`)
    } finally {
      readingRef.current = false
    }
  }

  const save = async () => {
    const change = { saved: !saved }
    savingRef.current = true
    setSaveError(null)
    onChange(id, change)
    try {
      await (saved ? unsaveArticle(id) : saveArticle(id))
      onChange(id, change)
    } catch (error) {
      onChange(id, { saved })
      setSaveError(`「あとで読む」を変えられませんでした: ${errorMessage(error)}`)
    } finally {
      savingRef.current = false
    }
  }

  return {
    errors: [readError, saveError].filter((error) => error !== null),
    open: () => void react('opened'),
    toggleRead: () => {
      if (!readingRef.current) void react(read ? 'unread' : 'read')
    },
    toggleSaved: () => {
      if (!savingRef.current) void save()
    },
  }
}
