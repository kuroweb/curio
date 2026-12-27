import type { ReactNode } from 'react'

import { EditionNavigation } from './EditionNavigation'
import { EditionView } from './EditionView'
import { ReadingKeys } from './ReadingKeys'
import { ReadingProgress } from './ReadingProgress'

import type { Edition } from '../api/types'
import type { ChangeArticle } from '../lib/change'

interface Props {
  edition: Edition
  noTopics: ReactNode
  onChange: ChangeArticle
}

export function EditionContent({ edition, noTopics, onChange }: Props) {
  const { topics } = edition

  return (
    <>
      {topics.length === 0 ? (
        noTopics
      ) : (
        <>
          <ReadingKeys />
          <ReadingProgress articles={topics.map((topic) => topic.articles[0])} />
          <EditionView topics={topics} onChange={onChange} />
        </>
      )}
      <EditionNavigation edition={edition} label='前後の紙面（下）' />
    </>
  )
}
