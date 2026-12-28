import type { ReactNode } from 'react'

import { Title } from '@mantine/core'

import { BriefList } from './BriefList'
import classes from './EditionView.module.css'
import { TopicItem } from './TopicItem'

import type { Edition, EditionTopic } from '../api/types'
import type { ChangeArticle } from '../lib/change'

interface SectionProps {
  title: string
  front?: boolean
  children: ReactNode
}

function Section({ title, front = false, children }: SectionProps) {
  return (
    <section aria-label={title} className={classes.section} data-front={front || undefined}>
      <Title order={2} className={classes.title}>
        {title}
      </Title>
      {children}
    </section>
  )
}

interface Props {
  edition: Edition
  onChange: ChangeArticle
}

export function EditionView({ edition, onChange }: Props) {
  const { issuedOn, topics } = edition
  const inSection = (section: EditionTopic['section']) =>
    topics.filter((topic) => topic.section === section)
  const [front] = inSection('front')
  const mains = inSection('main')
  const briefs = inSection('brief')

  return (
    <>
      {front && (
        <Section title='一面' front>
          <TopicItem topic={front} readingOrder={topics} onChange={onChange} />
        </Section>
      )}
      {mains.length > 0 && (
        <Section title='主な話題'>
          <ul className={classes.grid}>
            {mains.map((topic) => (
              <li key={topic.id}>
                <TopicItem topic={topic} readingOrder={topics} onChange={onChange} />
              </li>
            ))}
          </ul>
        </Section>
      )}
      {briefs.length > 0 && (
        <Section title='その他の話題'>
          <BriefList
            topics={briefs}
            readingOrder={topics}
            issuedOn={issuedOn}
            onChange={onChange}
          />
        </Section>
      )}
    </>
  )
}
