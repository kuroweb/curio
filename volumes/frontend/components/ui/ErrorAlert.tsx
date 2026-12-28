'use client'

import { useState } from 'react'

import { Alert, Group, Text } from '@mantine/core'

import { PendingButton } from './PendingButton'

interface Props {
  message: string
  onRetry?: () => Promise<void>
}

export function ErrorAlert({ message, onRetry }: Props) {
  const [retrying, setRetrying] = useState(false)

  const retry = async () => {
    setRetrying(true)
    await onRetry?.()
    setRetrying(false)
  }

  return (
    <Alert color='red'>
      <Group justify='space-between' gap='sm'>
        <Text inherit miw={0} style={{ overflowWrap: 'anywhere' }}>
          {message}
        </Text>
        {onRetry && (
          <PendingButton
            variant='default'
            size='xs'
            pending={retrying}
            onClick={() => void retry()}
          >
            {retrying ? '読み込み中' : 'もう一度読み込む'}
          </PendingButton>
        )}
      </Group>
    </Alert>
  )
}
