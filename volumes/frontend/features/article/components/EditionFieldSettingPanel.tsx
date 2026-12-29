'use client'

import { useCallback, useEffect, useState } from 'react'

import { Skeleton, Stack, Text, Title, VisuallyHidden } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { errorMessage } from '@/lib/format'

import { fetchEditionFieldSetting } from '../api/editionFieldSetting'

import { EditionFieldSettingForm } from './EditionFieldSettingForm'

import type { EditionFieldSetting } from '../api/types'

export function EditionFieldSettingPanel() {
  const [setting, setSetting] = useState<EditionFieldSetting | null>(null)
  const [error, setError] = useState<string | null>(null)

  const load = useCallback(async (signal: AbortSignal) => {
    try {
      const next = await fetchEditionFieldSetting(signal)
      if (signal.aborted) return
      setSetting(next)
      setError(null)
    } catch (error) {
      if (!signal.aborted) setError(errorMessage(error))
    }
  }, [])

  useEffect(() => {
    const controller = new AbortController()
    void load(controller.signal)
    return () => controller.abort()
  }, [load])

  return (
    <Stack component='section' aria-labelledby='edition-field-setting' maw={720}>
      <Title order={2} id='edition-field-setting'>
        重視する分野
      </Title>
      <Text size='sm'>
        これらの分野にとって大きな出来事かどうかで、記事の重要度を判断します。保存すると、次に組む紙面から使います。1つも指定しなければ、LLM
        が候補の記事から読み取ります。
      </Text>
      {error !== null && (
        <ErrorAlert
          message={`重視する分野を読み込めません: ${error}`}
          onRetry={() => load(new AbortController().signal)}
        />
      )}
      {setting === null && error === null && (
        <div role='status'>
          <VisuallyHidden>読み込み中</VisuallyHidden>
          <Skeleton height={36} aria-hidden='true' />
        </div>
      )}
      {setting !== null && <EditionFieldSettingForm setting={setting} />}
    </Stack>
  )
}
