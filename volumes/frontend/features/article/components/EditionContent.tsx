import type { ReactNode } from 'react'

import { EditionNavigation } from './EditionNavigation'
import { EditionView } from './EditionView'
import { ReadingProgress } from './ReadingProgress'

import type { Edition } from '../api/types'

interface Props {
  edition: Edition
  noTopics: ReactNode
  onReadChange: (id: number, read: boolean) => void
}

export function EditionContent({ edition, noTopics, onReadChange }: Props) {
  const { topics } = edition

  return (
    <>
      {topics.length === 0 ? (
        noTopics
      ) : (
        <>
          <ReadingProgress articles={topics.map((topic) => topic.articles[0])} />
          <EditionView topics={topics} onReadChange={onReadChange} />
        </>
      )}
      <EditionNavigation edition={edition} />
    </>
  )
}
