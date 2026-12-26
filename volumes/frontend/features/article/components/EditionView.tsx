import type { ReactNode } from 'react'

import { ArticleTitleList } from './ArticleTitleList'
import { TopicItem } from './TopicItem'

import type { Edition, EditionTopic } from '../api/types'

interface Props {
  edition: Edition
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

export function EditionView({ edition, onReadChange }: Props) {
  const { topics, droppedArticles, omittedCount } = edition
  const inSection = (section: EditionTopic['section']) =>
    topics.filter((topic) => topic.section === section)
  const [front] = inSection('front')
  const mains = inSection('main')
  const briefs = inSection('brief')

  return (
    <>
      {front ? (
        <Section title='一面'>
          <TopicItem topic={front} onReadChange={onReadChange} />
        </Section>
      ) : (
        <p className='border-t border-base-300 py-4 text-sm text-base-content/75'>
          {topics.length === 0
            ? '今日は、載せる話題がありませんでした。'
            : '今日は、一面にするほどの大きな出来事がありませんでした。'}
        </p>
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
      <div className='space-y-3 border-t border-base-300 pt-4 text-sm text-base-content/75'>
        {droppedArticles.length > 0 && (
          <details>
            <summary className='w-fit cursor-pointer py-1.5'>
              載せなかった記事 {droppedArticles.length}件
            </summary>
            <ArticleTitleList
              label='載せなかった記事'
              articles={droppedArticles}
              onReadChange={onReadChange}
            />
          </details>
        )}
        {omittedCount > 0 && (
          <p>候補が多かったため、ほかに{omittedCount}件の記事を紙面の候補から外しました。</p>
        )}
        <p>
          見出し、要約、理由は、記事の題名と本文の先頭をもとに LLM
          が書いたものです。誤りがあるかもしれません。
        </p>
      </div>
    </>
  )
}
