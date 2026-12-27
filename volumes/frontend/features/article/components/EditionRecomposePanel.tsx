'use client'

import { useState } from 'react'

import { Button, Group, Stack, Text, TextInput, Title } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { PendingButton } from '@/components/ui/PendingButton'
import { isDate, todayInJapan } from '@/lib/format'
import { usePolledData } from '@/lib/usePolledData'

import { fetchEditionRecompositions } from '../api/editionRecompositions'
import { useEditionCandidates } from '../hooks/useEditionCandidates'

import { EditionCandidates } from './EditionCandidates'
import { EditionRecompositionList } from './EditionRecompositionList'
import { RecomposeEditionDialog } from './RecomposeEditionDialog'

const REFRESH_INTERVAL_MS = 5_000

export function EditionRecomposePanel() {
  const [date, setDate] = useState('')
  const [dateError, setDateError] = useState<string | null>(null)
  const [confirming, setConfirming] = useState(false)
  const { data, error, refresh } = usePolledData(fetchEditionRecompositions, REFRESH_INTERVAL_MS)
  const candidates = useEditionCandidates()

  const withDate = (action: () => void) => {
    if (isDate(date)) action()
    else setDateError('日付を指定してください')
  }

  return (
    <Stack component='section' aria-labelledby='edition-recompose' maw={720} mt='xl'>
      <Title order={2} id='edition-recompose'>
        紙面を組み直す
      </Title>
      <TextInput
        type='date'
        label='日付'
        w={200}
        max={todayInJapan()}
        value={date}
        error={dateError}
        onChange={(event) => {
          setDate(event.currentTarget.value)
          setDateError(null)
          candidates.clear()
        }}
      />
      <Group gap='sm'>
        <PendingButton
          variant='default'
          pending={candidates.state.phase === 'loading'}
          onClick={() => withDate(() => void candidates.load(date))}
        >
          候補の記事を見る
        </PendingButton>
        <Button
          disabled={data?.remainingCount === 0}
          onClick={() => withDate(() => setConfirming(true))}
        >
          組み直す
        </Button>
        {data && (
          <Text size='sm' c='dimmed'>
            今日はあと{data.remainingCount}回
          </Text>
        )}
      </Group>
      {error !== null && (
        <ErrorAlert
          message={`組み直しの状況を読み込めません: ${error}`}
          onRetry={() => void refresh()}
        />
      )}
      {data && <EditionRecompositionList recompositions={data.recompositions} />}
      <EditionCandidates date={date} state={candidates.state} onChange={candidates.update} />
      <RecomposeEditionDialog
        date={date}
        opened={confirming}
        onStart={() => {
          setConfirming(false)
          void refresh()
        }}
        onClose={() => setConfirming(false)}
      />
    </Stack>
  )
}
