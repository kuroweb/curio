'use client'

import { useCallback, useEffect, useState } from 'react'

import { Group, Skeleton, Stack, Text, TextInput, Title, VisuallyHidden } from '@mantine/core'
import { useForm } from '@mantine/form'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { PendingButton } from '@/components/ui/PendingButton'
import { errorMessage } from '@/lib/format'

import { fetchEditionFieldSetting, updateEditionFieldSetting } from '../api/editionFieldSetting'

import classes from './EditionFieldSettingPanel.module.css'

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
    <Stack component='section' aria-labelledby='edition-field-setting' maw={720} mt='xl'>
      <Title order={2} id='edition-field-setting'>
        紙面で重視する分野
      </Title>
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

function EditionFieldSettingForm({ setting }: { setting: EditionFieldSetting }) {
  const form = useForm({
    initialValues: { fields: setting.fields ?? '' },
    onValuesChange: () => setSaved(false),
  })
  const [saving, setSaving] = useState(false)
  const [saved, setSaved] = useState(false)
  const [error, setError] = useState<string | null>(null)

  const submit = async (fields: string) => {
    setSaving(true)
    setSaved(false)
    setError(null)
    try {
      const next = await updateEditionFieldSetting(fields)
      form.setValues({ fields: next.fields ?? '' })
      setSaved(true)
    } catch (error) {
      setError(`保存できませんでした: ${errorMessage(error)}`)
    } finally {
      setSaving(false)
    }
  }

  return (
    <form
      noValidate
      onSubmit={form.onSubmit(({ fields }) => {
        if (!saving) void submit(fields)
      })}
    >
      <Stack>
        <TextInput
          label='分野'
          description='この分野にとって大きな出来事かどうかで、記事の重要度を判断します。空にすると、環境変数 EDITION_FIELDS の指定を使い、それもなければ LLM が候補の記事から読み取ります。'
          placeholder='例: 料理、園芸'
          maxLength={200}
          autoComplete='off'
          readOnly={saving}
          classNames={{ input: classes.input }}
          {...form.getInputProps('fields')}
        />
        {setting.defaultFields !== null && (
          <Text size='sm' style={{ overflowWrap: 'anywhere' }}>
            環境変数 EDITION_FIELDS の指定: {setting.defaultFields}
          </Text>
        )}
        {error !== null && <ErrorAlert message={error} />}
        <Group gap='sm'>
          <PendingButton type='submit' className={classes.button} pending={saving}>
            {saving ? '保存しています' : '保存する'}
          </PendingButton>
          <Text role='status' size='sm'>
            {saved && '保存しました。次に組む紙面から使います'}
          </Text>
        </Group>
      </Stack>
    </form>
  )
}
