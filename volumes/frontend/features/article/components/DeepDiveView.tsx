import type { ReactNode } from 'react'

import { Title } from '@mantine/core'

import { articleTitle } from '../lib/title'

import { ArticleItem } from './ArticleItem'
import { ArticleReference } from './ArticleReference'
import classes from './DeepDiveView.module.css'
import { ReadingKeys } from './ReadingKeys'
import { Summary } from './Summary'

import type { Article, DeepDive } from '../api/types'
import type { ChangeArticle } from '../lib/change'

function Section({ title, children }: { title: string; children: ReactNode }) {
  return (
    <section aria-label={title} className={classes.section}>
      <Title order={2} className={classes.title}>
        {title}
      </Title>
      {children}
    </section>
  )
}

interface ParagraphsProps {
  title: string
  paragraphs: DeepDive['whatHappened']
  articles: Article[]
  onChange: ChangeArticle
}

function Paragraphs({ title, paragraphs, articles, onChange }: ParagraphsProps) {
  if (paragraphs.length === 0) return null

  return (
    <Section title={title}>
      {paragraphs.map(({ text, articleIds }) => (
        <div key={text} className={classes.paragraph}>
          {text}
          {articles.length > 1 &&
            articles.map(
              (article, index) =>
                articleIds.includes(article.id) && (
                  <ArticleReference
                    key={article.id}
                    article={article}
                    number={index + 1}
                    onChange={onChange}
                  />
                ),
            )}
        </div>
      ))}
    </Section>
  )
}

interface Props {
  deepDive: DeepDive
  onChange: ChangeArticle
}

export function DeepDiveView({ deepDive, onChange }: Props) {
  const { topic, whatHappened, whatChanges, whoIsAffected, differences } = deepDive
  const { headline, summary, articles } = topic

  return (
    <article>
      <ReadingKeys />
      <Title className={classes.headline}>{headline}</Title>
      {summary !== null && (
        <div className={classes.summary}>
          <Summary lead>{summary}</Summary>
        </div>
      )}
      <Paragraphs
        title='何が起きたか'
        paragraphs={whatHappened}
        articles={articles}
        onChange={onChange}
      />
      <Paragraphs
        title='何が変わるか'
        paragraphs={whatChanges}
        articles={articles}
        onChange={onChange}
      />
      <Paragraphs
        title='誰に関係するか'
        paragraphs={whoIsAffected}
        articles={articles}
        onChange={onChange}
      />
      {articles.length > 1 && differences.length > 0 && (
        <Section title='記事ごとの違い'>
          {articles.map((article, index) =>
            differences
              .filter(({ articleId }) => articleId === article.id)
              .map(({ text }) => (
                <div key={article.id} className={classes.difference}>
                  <Title order={3} className={classes.differenceTitle}>
                    {articleTitle(article)}
                  </Title>
                  <div className={classes.paragraph}>
                    {text}
                    <ArticleReference article={article} number={index + 1} onChange={onChange} />
                  </div>
                </div>
              )),
          )}
        </Section>
      )}
      <Section title='元の記事'>
        <ol
          aria-label='元の記事'
          className={`${classes.articles} ${articles.length > 1 ? classes.numbered : ''}`}
        >
          {articles.map((article) => (
            <ArticleItem key={article.id} article={article} layout='detail' onChange={onChange} />
          ))}
        </ol>
      </Section>
    </article>
  )
}
