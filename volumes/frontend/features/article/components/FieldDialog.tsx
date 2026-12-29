'use client'

import { useState } from 'react'

import { Modal } from '@mantine/core'

import { MergeFieldForm } from './MergeFieldForm'
import { RenameFieldForm } from './RenameFieldForm'

import type { ManagedField } from '../api/types'

export type FieldAction =
  | { kind: 'rename'; field: ManagedField }
  | { kind: 'merge'; field: ManagedField; intoId: number | null }

interface Props {
  action: FieldAction
  fields: ManagedField[]
  opened: boolean
  onActionChange: (action: FieldAction) => void
  onComplete: (message: string) => void
  onClose: () => void
}

export function FieldDialog({
  action,
  fields,
  opened,
  onActionChange,
  onComplete,
  onClose,
}: Props) {
  const [saving, setSaving] = useState(false)
  const { kind, field } = action
  const props = {
    field,
    fields: fields.filter(({ id }) => id !== field.id),
    saving,
    onSavingChange: setSaving,
    onComplete,
    onClose,
  }

  return (
    <Modal
      opened={opened}
      onClose={() => {
        if (!saving) onClose()
      }}
      title={
        kind === 'rename'
          ? `「${field.name}」の名前を変える`
          : `「${field.name}」をほかの分野にまとめる`
      }
      closeButtonProps={{ 'aria-label': '閉じる' }}
      centered
      styles={{ title: { fontWeight: 600, overflowWrap: 'anywhere' } }}
    >
      {kind === 'rename' ? (
        <RenameFieldForm
          {...props}
          onMerge={(intoId) => onActionChange({ kind: 'merge', field, intoId })}
        />
      ) : (
        <MergeFieldForm {...props} intoId={action.intoId} />
      )}
    </Modal>
  )
}
