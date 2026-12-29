'use client'

import type { ReactNode } from 'react'
import { useId, useState } from 'react'

import { Anchor, Button, Stack, Text, Title } from '@mantine/core'
import Link from 'next/link'

import { fieldArticlesPath } from '../lib/path'

import classes from './FieldSection.module.css'

import type { ManagedField } from '../api/types'

interface Props {
  title: string
  description: string
  empty: string
  fields: ManagedField[]
  limit?: number
  action: (field: ManagedField) => ReactNode
}

export function FieldSection({
  title,
  description,
  empty,
  fields,
  limit = Infinity,
  action,
}: Props) {
  const headingId = useId()
  const [allShown, setAllShown] = useState(false)
  const shown = allShown ? fields : fields.slice(0, limit)

  return (
    <Stack component='section' aria-labelledby={headingId} gap='xs'>
      <Title order={2} id={headingId}>
        {title}
      </Title>
      <Text size='sm' c='dimmed'>
        {description}
      </Text>
      {fields.length === 0 ? (
        <Text size='sm'>{empty}</Text>
      ) : (
        <ul className={classes.rows}>
          {shown.map((field) => (
            <li key={field.id} className={classes.row}>
              <div className={classes.names}>
                <span className={classes.name}>{field.name}</span>
                {field.aliases.length > 0 && (
                  <Text size='sm' c='dimmed'>
                    同じ分野とみなす名前: {field.aliases.join('、')}
                  </Text>
                )}
              </div>
              <ArticleCount field={field} />
              {action(field)}
            </li>
          ))}
        </ul>
      )}
      {shown.length < fields.length && (
        <Button
          variant='subtle'
          className={classes.button}
          onClick={() => setAllShown(true)}
          style={{ alignSelf: 'center' }}
        >
          残りの{fields.length - shown.length}個も表示する
        </Button>
      )}
    </Stack>
  )
}

function ArticleCount({ field: { id, name, state, articleCount } }: { field: ManagedField }) {
  if (state === 'excluded' || articleCount === 0) {
    return (
      <Text size='sm' c='dimmed' className={classes.count}>
        {articleCount}件
      </Text>
    )
  }
  return (
    <Anchor
      component={Link}
      href={fieldArticlesPath(id)}
      size='sm'
      underline='always'
      className={classes.count}
      aria-label={`${name}の記事${articleCount}件`}
    >
      {articleCount}件
    </Anchor>
  )
}
