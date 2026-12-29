import { Button, Input, Skeleton, Text, VisuallyHidden } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { CheckIcon } from '@/components/ui/icons'
import { usePolledData } from '@/lib/usePolledData'

import { fetchFields } from '../api/fields'
import { isSameField, MAX_NAMES } from '../lib/editionField'

import classes from './FieldCandidates.module.css'

const REFRESH_INTERVAL_MS = 60_000

interface Props {
  names: string[]
  full: boolean
  onAdd: (name: string) => void
  onRemove: (name: string) => void
}

export function FieldCandidates({ names, full, onAdd, onRemove }: Props) {
  const { data: fields, error, refresh } = usePolledData(fetchFields, REFRESH_INTERVAL_MS)

  return (
    <div role='group' aria-labelledby='field-candidates' className={classes.root}>
      <Input.Label labelElement='div' id='field-candidates'>
        最近の記事の分野から足す
      </Input.Label>
      {error !== null && (
        <ErrorAlert message={`最近の記事の分野を読み込めません: ${error}`} onRetry={refresh} />
      )}
      {fields === null && error === null && (
        <div role='status'>
          <VisuallyHidden>読み込み中</VisuallyHidden>
          <Skeleton height={30} aria-hidden='true' />
        </div>
      )}
      {fields?.length === 0 && (
        <Text size='sm' c='dimmed'>
          分野の付いた記事は、まだありません
        </Text>
      )}
      {fields !== null && fields.length > 0 && (
        <div className={classes.fields}>
          {fields.map(({ id, name }) => {
            const added = names.some((other) => isSameField(other, name))
            return (
              <Button
                key={id}
                size='xs'
                variant={added ? 'light' : 'default'}
                className={classes.field}
                leftSection={added ? <CheckIcon /> : <span aria-hidden='true'>＋</span>}
                aria-pressed={added}
                disabled={full && !added}
                onClick={() => (added ? onRemove(name) : onAdd(name))}
              >
                {name}
              </Button>
            )
          })}
        </div>
      )}
      {full && (
        <Text size='sm' c='dimmed'>
          指定できるのは{MAX_NAMES}個までです。ほかの分野を足すには、どれかを外してください
        </Text>
      )}
    </div>
  )
}
