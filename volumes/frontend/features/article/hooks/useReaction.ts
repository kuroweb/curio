import { useRef, useState } from 'react'

import { createReaction } from '@/features/feedback/api/reactions'
import type { ReactionKind } from '@/features/feedback/api/types'
import { errorMessage } from '@/lib/format'

import type { Article } from '../api/types'

export function useReaction(
  { id, read }: Article,
  onReadChange: (id: number, read: boolean) => void,
) {
  const [error, setError] = useState<string | null>(null)
  const savingRef = useRef(false)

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

  const open = () => void react('opened')
  const toggle = () => {
    if (!savingRef.current) void react(read ? 'unread' : 'read')
  }

  return { error, open, toggle }
}
