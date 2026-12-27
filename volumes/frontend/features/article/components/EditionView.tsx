import type { ReactNode } from 'react'

import { TopicItem } from './TopicItem'

import type { EditionTopic } from '../api/types'

interface Props {
  topics: EditionTopic[]
  onReadChange: (id: number, read: boolean) => void
}

function Section({ title, children }: { title: string; children: ReactNode }) {
  return (
    <section aria-label={title} className='border-t border-base-300 pt-4 pb-6'>
      <h2 className='text-sm font-bold text-base-content/75'>{title}</h2>
      {children}
    </section>
  )
}

export function EditionView({ topics, onReadChange }: Props) {
  const inSection = (section: EditionTopic['section']) =>
    topics.filter((topic) => topic.section === section)
  const [front] = inSection('front')
  const mains = inSection('main')
  const briefs = inSection('brief')

  return (
    <>
      {front && (
        <Section title='一面'>
          <TopicItem topic={front} onReadChange={onReadChange} />
        </Section>
      )}
      {mains.length > 0 && (
        <Section title='主な話題'>
          <ul className='grid items-start gap-x-8 sm:grid-cols-2'>
            {mains.map((topic) => (
              <li key={topic.id}>
                <TopicItem topic={topic} onReadChange={onReadChange} />
              </li>
            ))}
          </ul>
        </Section>
      )}
      {briefs.length > 0 && (
        <Section title='短信'>
          <ul className='divide-y divide-base-300'>
            {briefs.map((topic) => (
              <li key={topic.id}>
                <TopicItem topic={topic} onReadChange={onReadChange} />
              </li>
            ))}
          </ul>
        </Section>
      )}
    </>
  )
}
