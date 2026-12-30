import { useState } from 'react'

import { Group, Stack, Text } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { PendingButton } from '@/components/ui/PendingButton'
import { errorMessage } from '@/lib/format'

import { updateFieldTabs } from '../api/fieldTabSetting'

import classes from './FieldManager.module.css'
import { FieldToggleButton } from './FieldToggleButton'

import type { Field } from '../api/types'

interface Props {
  fields: Field[]
  savedTabs: Field[]
  onSave: (tabs: Field[]) => void
}

export function FieldTabSettingForm({ fields, savedTabs, onSave }: Props) {
  // null は、まだ付け外ししていない。
  const [draft, setDraft] = useState<number[] | null>(null)
  const [saving, setSaving] = useState(false)
  const [saved, setSaved] = useState(false)
  const [error, setError] = useState<string | null>(null)
  // 選んだあとに除外した分野を除く。
  const selectable = (id: number) => fields.some((field) => field.id === id)
  const savedIds = savedTabs.map(({ id }) => id).filter(selectable)
  const ids = (draft ?? savedIds).filter(selectable)
  const changed = ids.join() !== savedIds.join()

  const save = async () => {
    setSaving(true)
    setSaved(false)
    setError(null)
    try {
      onSave(await updateFieldTabs(ids))
      // 保存している間に付け外しした分を、消さない。
      setDraft((current) => (current === draft ? null : current))
      setSaved(true)
    } catch (error) {
      setError(`保存できませんでした: ${errorMessage(error)}`)
    } finally {
      setSaving(false)
    }
  }

  if (fields.length === 0) return <Text size='sm'>選べる分野はまだありません</Text>

  return (
    <Stack>
      <Group role='group' aria-labelledby='field-tab-setting' gap='xs'>
        {fields.map(({ id, name }) => {
          const selected = ids.includes(id)
          return (
            <FieldToggleButton
              key={id}
              name={name}
              selected={selected}
              selectedMark={ids.indexOf(id) + 1}
              onClick={() =>
                setDraft(selected ? ids.filter((other) => other !== id) : [...ids, id])
              }
            />
          )
        })}
      </Group>
      {error !== null && <ErrorAlert message={error} />}
      <Group gap='sm'>
        <PendingButton className={classes.button} pending={saving} onClick={() => void save()}>
          {saving ? '保存しています' : '保存する'}
        </PendingButton>
        <Text role='status' size='sm'>
          {changed ? '変更はまだ保存していません' : saved && '保存しました'}
        </Text>
      </Group>
    </Stack>
  )
}
