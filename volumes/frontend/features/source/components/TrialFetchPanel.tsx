import { Alert, Box, List, Text } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { PendingButton } from '@/components/ui/PendingButton'

import { useTrialFetch } from '../hooks/useTrialFetch'

import classes from './TrialFetchPanel.module.css'

import type { CreateTrialFetchRequest, TrialFetch } from '../api/types'

interface Props {
  target: CreateTrialFetchRequest
  validate: () => boolean
}

export function TrialFetchPanel({ target, validate }: Props) {
  const { state, start } = useTrialFetch()

  return (
    <div>
      <PendingButton
        variant='default'
        className={classes.button}
        pending={state.phase === 'running'}
        onClick={() => {
          if (validate()) void start(target)
        }}
      >
        試しに取得する
      </PendingButton>
      <div aria-live='polite'>
        {state.phase === 'running' && (
          <Text size='sm' mt='sm'>
            取得しています
          </Text>
        )}
        {state.phase === 'done' && <TrialFetchResult result={state.result} />}
      </div>
      {state.phase === 'failed' && (
        <Box mt='sm'>
          <ErrorAlert message={`取得できませんでした: ${state.message}`} />
        </Box>
      )}
    </div>
  )
}

function TrialFetchResult({ result }: { result: TrialFetch }) {
  const itemCount = result.itemCount ?? 0
  const restCount = itemCount - result.titles.length
  if (itemCount === 0) {
    return <Alert role='note' color='yellow' mt='sm' title='記事が見つかりませんでした' />
  }

  return (
    <Alert role='note' color='green' mt='sm' title={`${itemCount}件の記事を読み取れました`}>
      <List size='sm' mah={288} style={{ overflow: 'auto', overflowWrap: 'anywhere' }}>
        {result.titles.map((title, index) => (
          // eslint-disable-next-line @eslint-react/no-array-index-key -- 題名は重複することがあり、並びは変わらない
          <List.Item key={index}>{title}</List.Item>
        ))}
      </List>
      {restCount > 0 && (
        <Text size='sm' mt='xs' c='dimmed'>
          ほか{restCount}件
        </Text>
      )}
    </Alert>
  )
}
