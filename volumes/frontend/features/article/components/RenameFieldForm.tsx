'use client'

import { useState } from 'react'

import { Button, Group, Stack, Text, TextInput } from '@mantine/core'
import { useForm } from '@mantine/form'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { PendingButton } from '@/components/ui/PendingButton'
import { errorMessage } from '@/lib/format'

import { renameField } from '../api/managedFields'
import { isSameField, MAX_NAME_LENGTH } from '../lib/editionField'

import classes from './FieldForm.module.css'

import type { ManagedField } from '../api/types'

interface Props {
  field: ManagedField
  fields: ManagedField[]
  saving: boolean
  onSavingChange: (saving: boolean) => void
  onMerge: (intoId: number) => void
  onComplete: (message: string) => void
  onClose: () => void
}

function squish(name: string): string {
  return name.trim().replace(/\s+/g, ' ')
}

export function RenameFieldForm({
  field,
  fields,
  saving,
  onSavingChange,
  onMerge,
  onComplete,
  onClose,
}: Props) {
  const [error, setError] = useState<string | null>(null)
  const findSame = (name: string) => fields.find((other) => isSameField(other.name, name))
  const form = useForm({
    initialValues: { name: field.name },
    validate: {
      name: (value) => {
        const name = squish(value)
        if (name === '') return '分野の名前を入力してください'
        if ([...name].length > MAX_NAME_LENGTH) {
          return `分野の名前は${MAX_NAME_LENGTH}文字以内で入力してください`
        }
        return findSame(name)?.state === 'excluded'
          ? `「${findSame(name)?.name}」は外した分野にあります。先に戻してください`
          : null
      },
    },
  })
  const same = findSame(form.values.name)
  const mergeTarget = same?.state === 'excluded' ? undefined : same

  const submit = async (value: string) => {
    if (saving) return
    if (mergeTarget) {
      onMerge(mergeTarget.id)
      return
    }
    const name = squish(value)
    if (name === field.name) {
      onClose()
      return
    }
    onSavingChange(true)
    setError(null)
    try {
      await renameField(field.id, name)
      onComplete(`「${field.name}」の名前を「${name}」に変えました`)
    } catch (error) {
      setError(`名前を変えられませんでした: ${errorMessage(error)}`)
    } finally {
      onSavingChange(false)
    }
  }

  return (
    <form
      noValidate
      onSubmit={form.onSubmit(
        ({ name }) => void submit(name),
        () => form.getInputNode('name')?.focus(),
      )}
    >
      <Stack>
        <TextInput
          label='新しい名前'
          data-autofocus
          autoComplete='off'
          classNames={{ input: classes.input }}
          {...form.getInputProps('name')}
        />
        <div aria-live='polite'>
          {mergeTarget ? (
            <Text size='sm' style={{ overflowWrap: 'anywhere' }}>
              「{mergeTarget.name}」はすでにあります。同じ名前にするには、「{field.name}
              」をまとめて1つにします。
            </Text>
          ) : (
            <Text size='sm' c='dimmed' style={{ overflowWrap: 'anywhere' }}>
              付いている記事はそのままです。LLM がこれから「{field.name}
              」と書いても、新しい名前で付けます。紙面で重視する分野に同じ名前があれば、それも変わります。
            </Text>
          )}
        </div>
        {error !== null && <ErrorAlert message={error} />}
        <Group justify='flex-end' gap='sm'>
          <Button variant='default' className={classes.button} disabled={saving} onClick={onClose}>
            キャンセル
          </Button>
          <PendingButton type='submit' className={classes.button} pending={saving}>
            {mergeTarget ? 'まとめる内容を確かめる' : saving ? '変えています' : '変える'}
          </PendingButton>
        </Group>
      </Stack>
    </form>
  )
}
