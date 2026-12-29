'use client'

import { useEffect, useRef, useState } from 'react'

import { Button, Group, NativeSelect, Stack, Text } from '@mantine/core'
import { useForm } from '@mantine/form'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { PendingButton } from '@/components/ui/PendingButton'
import { errorMessage } from '@/lib/format'

import { mergeField } from '../api/managedFields'

import classes from './FieldForm.module.css'

import type { ManagedField } from '../api/types'

interface Props {
  field: ManagedField
  fields: ManagedField[]
  intoId: number | null
  saving: boolean
  onSavingChange: (saving: boolean) => void
  onComplete: (message: string) => void
  onClose: () => void
}

const GROUPS = [
  { state: 'active', label: '使っている分野' },
  { state: 'inactive', label: '最近の記事にない分野' },
] as const

export function MergeFieldForm({
  field,
  fields,
  intoId,
  saving,
  onSavingChange,
  onComplete,
  onClose,
}: Props) {
  const [error, setError] = useState<string | null>(null)
  const selectRef = useRef<HTMLSelectElement>(null)
  const form = useForm({
    initialValues: { intoId: intoId === null ? '' : String(intoId) },
    validate: {
      intoId: (value) =>
        fields.some(({ id }) => String(id) === value) ? null : 'まとめる先を選んでください',
    },
  })
  const into = fields.find(({ id }) => String(id) === form.values.intoId)

  // 名前の変更から切り替わると、押したボタンが消えてフォーカスが失われる。
  useEffect(() => selectRef.current?.focus(), [])

  const submit = async () => {
    if (saving || !into) return
    onSavingChange(true)
    setError(null)
    try {
      await mergeField(field.id, into.id)
      onComplete(`「${field.name}」を「${into.name}」にまとめました`)
    } catch (error) {
      setError(`まとめられませんでした: ${errorMessage(error)}`)
    } finally {
      onSavingChange(false)
    }
  }

  return (
    <form
      noValidate
      onSubmit={form.onSubmit(
        () => void submit(),
        () => selectRef.current?.focus(),
      )}
    >
      <Stack>
        <NativeSelect
          label='まとめる先'
          data-autofocus
          classNames={{ input: classes.input }}
          {...form.getInputProps('intoId')}
          ref={selectRef}
        >
          <option value=''>選んでください</option>
          {GROUPS.map(({ state, label }) => {
            const options = fields.filter((other) => other.state === state)
            return (
              options.length > 0 && (
                <optgroup key={state} label={label}>
                  {options.map(({ id, name }) => (
                    <option key={id} value={id}>
                      {name}
                    </option>
                  ))}
                </optgroup>
              )
            )
          })}
        </NativeSelect>
        <Stack gap='xs' aria-live='polite' style={{ overflowWrap: 'anywhere' }}>
          {into && (
            <>
              <Text size='sm'>
                「{field.name}」の記事 <strong>{field.articleCount}件</strong> を「{into.name}
                」に付け替え、「{field.name}」を消します。
              </Text>
              <Text size='sm'>
                LLM がこれから「{field.name}」と書いた記事にも、「{into.name}
                」を付けます。紙面で重視する分野に「{field.name}」があれば、「{into.name}
                」に変わります。
              </Text>
            </>
          )}
          <Text size='sm' fw={600} c='var(--mantine-color-error)'>
            まとめると、元には戻せません。
          </Text>
        </Stack>
        {error !== null && <ErrorAlert message={error} />}
        <Group justify='flex-end' gap='sm'>
          <Button variant='default' className={classes.button} disabled={saving} onClick={onClose}>
            キャンセル
          </Button>
          <PendingButton type='submit' color='danger' className={classes.button} pending={saving}>
            {saving ? 'まとめています' : 'まとめる'}
          </PendingButton>
        </Group>
      </Stack>
    </form>
  )
}
