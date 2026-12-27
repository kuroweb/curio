import { Button, Loader, Stack, Text } from '@mantine/core'

import { ErrorAlert } from './ErrorAlert'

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
        // disabled にすると、読み込みに失敗したときキーボードの位置が失われる。
        <Button
          variant='default'
          aria-disabled={loading}
          leftSection={loading && <Loader size='xs' />}
          onClick={onLoad}
        >
          {loading ? '読み込み中' : '続きを読み込む'}
        </Button>
      ) : (
        <Text size='sm' c='dimmed'>
          すべて表示しました
        </Text>
      )}
    </Stack>
  )
}
