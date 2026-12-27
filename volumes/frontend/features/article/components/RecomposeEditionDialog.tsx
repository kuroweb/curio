'use client'

import { useEffect, useState } from 'react'

import { Button, Group, Modal, Skeleton, Stack, Text, VisuallyHidden } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { PendingButton } from '@/components/ui/PendingButton'
import { errorMessage, formatDay } from '@/lib/format'

import { createEditionRecomposition } from '../api/editionRecompositions'
import { fetchEdition } from '../api/editions'

interface Props {
  date: string
  opened: boolean
  onStart: () => void
  onClose: () => void
}

export function RecomposeEditionDialog({ date, opened, onStart, onClose }: Props) {
  const [starting, setStarting] = useState(false)

  return (
    <Modal
      opened={opened}
      onClose={() => {
        if (!starting) onClose()
      }}
      title={`${formatDay(date)}の紙面を組みますか？`}
      closeButtonProps={{ 'aria-label': '閉じる' }}
      centered
      styles={{ title: { fontWeight: 600 } }}
    >
      <Confirmation
        date={date}
        starting={starting}
        onStartingChange={setStarting}
        onStart={onStart}
        onClose={onClose}
      />
    </Modal>
  )
}

interface ConfirmationProps extends Omit<Props, 'opened'> {
  starting: boolean
  onStartingChange: (starting: boolean) => void
}

function Confirmation({ date, starting, onStartingChange, onStart, onClose }: ConfirmationProps) {
  const [exists, setExists] = useState<boolean | null>(null)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    const controller = new AbortController()
    const { signal } = controller
    const load = async () => {
      try {
        const edition = await fetchEdition(date, signal)
        if (!signal.aborted) setExists(edition !== null)
      } catch (error) {
        if (!signal.aborted) setError(`いまの紙面を調べられません: ${errorMessage(error)}`)
      }
    }
    void load()
    return () => controller.abort()
  }, [date])

  const submit = async () => {
    onStartingChange(true)
    setError(null)
    try {
      await createEditionRecomposition(date)
      onStart()
    } catch (error) {
      setError(`始められませんでした: ${errorMessage(error)}`)
    } finally {
      onStartingChange(false)
    }
  }

  return (
    <Stack>
      <div aria-live='polite'>
        {exists === null && error === null && (
          <>
            <VisuallyHidden>いまの紙面を調べています</VisuallyHidden>
            <Skeleton height={14} aria-hidden='true' />
          </>
        )}
        {exists === true && (
          <Text size='sm'>
            いまの紙面と深掘りは、組み終えると新しいものに置き換わります。元には戻せません。組めなかったときは、いまの紙面が残ります。
          </Text>
        )}
        {exists === false && <Text size='sm'>この日の紙面はまだありません。新しく作ります。</Text>}
      </div>
      {error !== null && <ErrorAlert message={error} />}
      <Group justify='flex-end' gap='sm'>
        <Button variant='default' data-autofocus disabled={starting} onClick={onClose}>
          キャンセル
        </Button>
        <PendingButton
          color={exists ? 'danger' : undefined}
          disabled={exists === null}
          pending={starting}
          onClick={() => void submit()}
        >
          {exists ? '置き換える' : '作る'}
        </PendingButton>
      </Group>
    </Stack>
  )
}
