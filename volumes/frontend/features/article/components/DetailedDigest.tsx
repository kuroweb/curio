'use client'

import { Title } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'

import { fetchDetailedDigest, requestDetailedDigest } from '../api/readingAids'
import { useReadingAid } from '../hooks/useReadingAid'

import classes from './DetailedDigest.module.css'
import { ReadingAidRequest } from './ReadingAidRequest'

export function DetailedDigest({ articleId }: { articleId: number }) {
  const { data, error, refresh, requesting, requestError, request } = useReadingAid(
    `detailed-digest-${articleId}`,
    articleId,
    fetchDetailedDigest,
    requestDetailedDigest,
  )
  if (error !== null) {
    return (
      <ErrorAlert message={`詳しい要点を読み込めません: ${error}`} onRetry={() => void refresh()} />
    )
  }
  if (!data?.available) return null

  const { points, novelty, terms } = data
  return (
    <section aria-label='詳しい要点' className={classes.digest}>
      <Title order={2} className={classes.title}>
        詳しい要点
      </Title>
      <ReadingAidRequest
        aid={data}
        requesting={requesting}
        requestError={requestError}
        label='詳しい要点を作る'
        writingLabel='作成中'
        onRequest={() => void request()}
      />
      {points.length > 0 && (
        <ul className={classes.points}>
          {points.map((point) => (
            <li key={point}>{point}</li>
          ))}
        </ul>
      )}
      {novelty !== null && (
        <>
          <Title order={3} className={classes.subtitle}>
            何が新しいか
          </Title>
          <p className={classes.novelty}>{novelty}</p>
        </>
      )}
      {terms.length > 0 && (
        <>
          <Title order={3} className={classes.subtitle}>
            言葉の補足
          </Title>
          <dl className={classes.terms}>
            {terms.map(({ term, description }) => (
              <div key={term}>
                <dt>{term}</dt>
                <dd>{description}</dd>
              </div>
            ))}
          </dl>
        </>
      )}
    </section>
  )
}
