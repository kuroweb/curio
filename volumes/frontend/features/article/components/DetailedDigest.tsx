'use client'

import { useState } from 'react'

import { Button, Skeleton, Title } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { readSnapshot, useSnapshot } from '@/lib/returnPosition'

import { fetchDetailedDigest, requestDetailedDigest } from '../api/readingAids'
import { useReadingAid } from '../hooks/useReadingAid'

import classes from './DetailedDigest.module.css'
import { ReadingAidProgress } from './ReadingAidProgress'

export function DetailedDigest({ articleId }: { articleId: number }) {
  const name = `detailed-digest-${articleId}`
  const openedName = `${name}-opened`
  const [opened, setOpened] = useState(() => readSnapshot<boolean>(openedName) ?? false)
  useSnapshot(openedName, opened)
  const { data, error, refresh, writing, failure, request } = useReadingAid(
    name,
    articleId,
    fetchDetailedDigest,
    requestDetailedDigest,
  )
  if (error !== null) {
    return (
      <div className={classes.section}>
        <ErrorAlert
          message={`詳しい要点を読み込めません: ${error}`}
          onRetry={() => void refresh()}
        />
      </div>
    )
  }
  if (data === null) return <Skeleton width={108} height={36} aria-hidden='true' />
  if (!data.available) return null

  const { status, points, novelty, terms } = data
  const toggle = () => {
    setOpened(!opened)
    if (!opened && status === null && !writing) void request()
  }

  return (
    <>
      <Button variant='default' size='sm' aria-expanded={opened} onClick={toggle}>
        詳しい要点
      </Button>
      {opened && (
        <section aria-label='詳しい要点' className={classes.section}>
          <ReadingAidProgress
            writing={writing}
            label={status === 'running' ? '作成中' : '順番待ち'}
          />
          {failure !== null && <ErrorAlert message={`作れませんでした: ${failure}`} />}
          {!writing && status !== 'succeeded' && (
            <Button variant='default' size='sm' mt='sm' onClick={() => void request()}>
              もう一度作る
            </Button>
          )}
          {points.length > 0 && (
            <ul className={classes.points}>
              {points.map((point) => (
                <li key={point}>{point}</li>
              ))}
            </ul>
          )}
          {novelty !== null && (
            <>
              <Title order={2} className={classes.subtitle}>
                何が新しいか
              </Title>
              <p className={classes.novelty}>{novelty}</p>
            </>
          )}
          {terms.length > 0 && (
            <>
              <Title order={2} className={classes.subtitle}>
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
      )}
    </>
  )
}
