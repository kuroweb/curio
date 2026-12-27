import { Stack, Text } from '@mantine/core'

import { ErrorAlert } from './ErrorAlert'
import { PendingButton } from './PendingButton'

interface Props {
  hasMore: boolean
  loading: boolean
  error: string | null
  onLoad: () => void
}

export function LoadMore({ hasMore, loading, error, onLoad }: Props) {
  return (
    <Stack align='center' mt='lg'>
      {error !== null && <ErrorAlert message={`続きを読み込めません: ${error}`} />}
      {hasMore ? (
        <PendingButton variant='default' pending={loading} onClick={onLoad}>
          {loading ? '読み込み中' : '続きを読み込む'}
        </PendingButton>
      ) : (
        <Text size='sm' c='dimmed'>
          すべて表示しました
        </Text>
      )}
    </Stack>
  )
}
