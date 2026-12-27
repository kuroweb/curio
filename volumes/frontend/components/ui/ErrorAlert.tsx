import { Alert, Button, Group, Text } from '@mantine/core'

interface Props {
  message: string
  onRetry?: () => void
}

export function ErrorAlert({ message, onRetry }: Props) {
  return (
    <Alert color='red'>
      <Group justify='space-between' gap='sm'>
        <Text inherit miw={0} style={{ overflowWrap: 'anywhere' }}>
          {message}
        </Text>
        {onRetry && (
          <Button variant='default' size='xs' onClick={onRetry}>
            もう一度読み込む
          </Button>
        )}
      </Group>
    </Alert>
  )
}
