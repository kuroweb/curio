'use client'

import { useCallback, useEffect, useState } from 'react'

import { Skeleton, Stack, Text, Title, VisuallyHidden } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { errorMessage } from '@/lib/format'

import { fetchEditionFieldSetting } from '../api/editionFieldSetting'
import { fetchManagedFields } from '../api/managedFields'

import { EditionFieldSettingForm } from './EditionFieldSettingForm'

import type { EditionFieldSetting, ManagedField } from '../api/types'

interface Loaded {
  setting: EditionFieldSetting
  fields: ManagedField[]
}

export function EditionFieldSettingPanel() {
  const [loaded, setLoaded] = useState<Loaded | null>(null)
  const [error, setError] = useState<string | null>(null)

  const load = useCallback(async (signal: AbortSignal) => {
    try {
      const [setting, fields] = await Promise.all([
        fetchEditionFieldSetting(signal),
        fetchManagedFields(signal),
      ])
      if (signal.aborted) return
      setLoaded({ setting, fields })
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
        重視するタグ
      </Title>
      <Text size='sm'>
        選んだタグに関わる重要な記事ほど、紙面で大きく扱います。1つも選ばなければ、何を重視するかを、集めた記事から自動で判断します。保存すると、次に組む紙面から反映されます。
      </Text>
      {error !== null && (
        <ErrorAlert
          message={`重視するタグを読み込めません: ${error}`}
          onRetry={() => load(new AbortController().signal)}
        />
      )}
      {loaded === null && error === null && (
        <div role='status'>
          <VisuallyHidden>読み込み中</VisuallyHidden>
          <Skeleton height={36} aria-hidden='true' />
        </div>
      )}
      {loaded !== null && (
        <EditionFieldSettingForm
          setting={loaded.setting}
          fieldNames={loaded.fields.filter(({ excluded }) => !excluded).map(({ name }) => name)}
        />
      )}
    </Stack>
  )
}
