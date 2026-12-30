'use client'

import { useState } from 'react'

import { Button, Group, Modal, Stack, TextInput } from '@mantine/core'
import { useForm } from '@mantine/form'

import { PendingButton } from '@/components/ui/PendingButton'
import { errorMessage } from '@/lib/format'

import { updateField } from '../api/managedFields'

import classes from './FieldManager.module.css'

import type { ManagedField } from '../api/types'

interface Props {
  field: ManagedField
  opened: boolean
  onRename: (message: string) => void
  onClose: () => void
}

export function RenameFieldDialog({ field, opened, onRename, onClose }: Props) {
  const [saving, setSaving] = useState(false)

  return (
    <Modal
      opened={opened}
      onClose={() => {
        if (!saving) onClose()
      }}
      title={`「${field.name}」の名前を変更`}
      closeButtonProps={{ 'aria-label': '閉じる' }}
      centered
      styles={{ title: { fontWeight: 600, overflowWrap: 'anywhere' } }}
    >
      <RenameFieldForm
        field={field}
        saving={saving}
        onSavingChange={setSaving}
        onRename={onRename}
        onClose={onClose}
      />
    </Modal>
  )
}

interface FormProps extends Omit<Props, 'opened'> {
  saving: boolean
  onSavingChange: (saving: boolean) => void
}

// 閉じると Modal の中身ごと消えるので、取り消した入力が、次に開いたときに残らない。
function RenameFieldForm({ field, saving, onSavingChange, onRename, onClose }: FormProps) {
  const form = useForm({
    // 名前がないと、誤りのときに、同じ項目を持つ追加のフォームへフォーカスが移る。
    name: 'rename-field',
    initialValues: { name: field.name },
    validate: {
      name: (name) => (name.trim() === '' ? 'タグの名前を入力してください' : null),
    },
  })

  const submit = async (input: string) => {
    if (saving) return
    onSavingChange(true)
    try {
      const { name } = await updateField(field.id, { name: input })
      onRename(`「${field.name}」を「${name}」に変更しました`)
    } catch (error) {
      form.setFieldError('name', errorMessage(error))
      form.getInputNode('name')?.focus()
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
        <Group justify='flex-end' gap='sm'>
          <Button variant='default' disabled={saving} onClick={onClose}>
            キャンセル
          </Button>
          <PendingButton type='submit' pending={saving}>
            {saving ? '変更しています' : '変更する'}
          </PendingButton>
        </Group>
      </Stack>
    </form>
  )
}
