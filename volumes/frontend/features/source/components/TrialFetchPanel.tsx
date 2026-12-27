import { List, Paper, Stack, Text } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { PendingButton } from '@/components/ui/PendingButton'

import { useTrialFetch } from '../hooks/useTrialFetch'

import type { CreateTrialFetchRequest } from '../api/types'

interface Props {
  target: CreateTrialFetchRequest
  validate: () => boolean
}

export function TrialFetchPanel({ target, validate }: Props) {
  const { state, start } = useTrialFetch()

  return (
    <Stack gap='sm' align='flex-start'>
      <PendingButton
        variant='default'
        pending={state.phase === 'running'}
        onClick={() => {
          if (validate()) void start(target)
        }}
      >
        試しに取得する
      </PendingButton>
      <div aria-live='polite' style={{ width: '100%' }}>
        {state.phase === 'running' && <Text size='sm'>取得しています</Text>}
        {state.phase === 'done' && (
          <Paper withBorder p='md'>
            <Text size='sm' fw={600}>
              {state.result.itemCount}件の記事を読み取れました
            </Text>
            <List
              size='sm'
              mt='xs'
              mah={288}
              style={{ overflow: 'auto', overflowWrap: 'anywhere' }}
            >
              {state.result.titles.map((title, index) => (
                // eslint-disable-next-line @eslint-react/no-array-index-key -- 題名は重複することがあり、並びは変わらない
                <List.Item key={index}>{title}</List.Item>
              ))}
            </List>
            {state.result.itemCount !== null &&
              state.result.itemCount > state.result.titles.length && (
                <Text size='sm' mt='xs' c='dimmed'>
                  ほか{state.result.itemCount - state.result.titles.length}件
                </Text>
              )}
          </Paper>
        )}
      </div>
      {state.phase === 'failed' && (
        <ErrorAlert message={`取得できませんでした: ${state.message}`} />
      )}
    </Stack>
  )
}
