import { Group, Loader, Stack, Text } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { PendingButton } from '@/components/ui/PendingButton'

import type { ArticleReadingAidStatus } from '../api/types'

interface Props {
  aid: { status: ArticleReadingAidStatus | null; error: string | null; remainingCount: number }
  requesting: boolean
  requestError: string | null
  label: string
  writingLabel: string
  onRequest: () => void
}

export function ReadingAidRequest({
  aid: { status, error, remainingCount },
  requesting,
  requestError,
  label,
  writingLabel,
  onRequest,
}: Props) {
  const writing = status === 'queued' || status === 'running'
  const failure = requestError ?? error

  return (
    <Stack gap='sm'>
      <div role='status'>
        {writing && (
          <Group gap='xs'>
            <Loader size='xs' aria-hidden='true' />
            <Text size='sm'>{status === 'queued' ? '順番待ち' : writingLabel}</Text>
          </Group>
        )}
      </div>
      {failure !== null && <ErrorAlert message={`作れませんでした: ${failure}`} />}
      {!writing && status !== 'succeeded' && (
        <Group gap='sm'>
          <PendingButton
            variant='default'
            size='sm'
            pending={requesting}
            disabled={remainingCount === 0}
            onClick={onRequest}
          >
            {status === 'failed' ? 'もう一度作る' : label}
          </PendingButton>
          <Text size='sm' c='dimmed'>
            今日はあと{remainingCount}回
          </Text>
        </Group>
      )}
    </Stack>
  )
}
