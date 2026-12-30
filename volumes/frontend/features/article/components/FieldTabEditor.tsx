import { useState } from 'react'

import { ActionIcon, Modal, Stack, Text, Title } from '@mantine/core'
import { useListState } from '@mantine/hooks'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { PendingButton } from '@/components/ui/PendingButton'
import { AddCircleIcon } from '@/components/ui/icons'
import { errorMessage } from '@/lib/format'
import { usePolledData } from '@/lib/usePolledData'

import { updateFieldTabs } from '../api/fieldTabSetting'
import { fetchManagedFields } from '../api/managedFields'
import { tileColorClass } from '../lib/tileColor'

import classes from './FieldTabEditor.module.css'
import { SortableFieldTabs } from './SortableFieldTabs'

import type { Field } from '../api/types'

const REFRESH_INTERVAL_MS = 60_000

interface Props {
  // いまタブに出ている分野。
  fields: Field[]
  opened: boolean
  onSave: (saved: Field[]) => void
  onClose: () => void
}

export function FieldTabEditor({ fields, opened, onSave, onClose }: Props) {
  const [saving, setSaving] = useState(false)

  return (
    <Modal
      opened={opened}
      onClose={() => {
        if (!saving) onClose()
      }}
      title='タブの編集'
      closeButtonProps={{ 'aria-label': '閉じる' }}
      centered
      classNames={{ root: classes.root, content: classes.content }}
      styles={{ title: { fontWeight: 600 } }}
    >
      <FieldTabForm
        fields={fields}
        saving={saving}
        onSavingChange={setSaving}
        onSave={onSave}
        onClose={onClose}
      />
    </Modal>
  )
}

interface FormProps extends Omit<Props, 'opened'> {
  saving: boolean
  onSavingChange: (saving: boolean) => void
}

// 閉じると Modal の中身ごと消えるので、保存しなかった変更が、次に開いたときに残らない。
function FieldTabForm({ fields, saving, onSavingChange, onSave, onClose }: FormProps) {
  // 開いている間に fields が読み直されても、変えたかどうかは、開いたときの順と比べる。
  const [initial] = useState(fields)
  const [shown, shownHandlers] = useListState(initial)
  const { data, error: loadError, refresh } = usePolledData(fetchManagedFields, REFRESH_INTERVAL_MS)
  const [error, setError] = useState<string | null>(null)
  const hidden = data?.filter(
    ({ id, excluded }) => !excluded && !shown.some((field) => field.id === id),
  )

  const save = async () => {
    const ids = shown.map(({ id }) => id)
    // 送ると、すべて出す未設定の状態が、いまの分野だけの指定に変わる。
    if (ids.join() === initial.map(({ id }) => id).join()) {
      onClose()
      return
    }
    onSavingChange(true)
    setError(null)
    try {
      onSave(await updateFieldTabs(ids))
    } catch (error) {
      setError(`保存できませんでした: ${errorMessage(error)}`)
    } finally {
      onSavingChange(false)
    }
  }

  return (
    <Stack gap='sm'>
      <Title order={3}>出している分野</Title>
      <Text size='sm' c='dimmed'>
        右のつまみを動かすと、順番が替わります。
      </Text>
      <SortableFieldTabs
        fields={shown}
        onReorder={(from, to) => shownHandlers.reorder({ from, to })}
        onRemove={(id) => shownHandlers.filter((field) => field.id !== id)}
      />
      {shown.length === 0 && (
        <Text size='sm'>1つも出さずに保存すると、絞り込みに出る分野をすべて出します。</Text>
      )}
      <Title order={3} mt='md'>
        出していない分野
      </Title>
      {loadError !== null && (
        <ErrorAlert message={`分野を読み込めません: ${loadError}`} onRetry={refresh} />
      )}
      {data === null && loadError === null && <ListSkeleton />}
      {hidden?.length === 0 && <Text size='sm'>出していない分野はありません</Text>}
      {hidden !== undefined && hidden.length > 0 && (
        <ul aria-label='出していない分野' className={classes.rows}>
          {hidden.map(({ id, name }) => (
            <li key={id} className={classes.row}>
              <ActionIcon
                size={44}
                variant='subtle'
                aria-label={`${name}を出す`}
                onClick={() => shownHandlers.append({ id, name })}
              >
                <AddCircleIcon />
              </ActionIcon>
              <span className={`${classes.mark} ${tileColorClass(id)}`} />
              <span className={classes.name}>{name}</span>
            </li>
          ))}
        </ul>
      )}
      <Stack gap='sm' className={classes.footer}>
        {error !== null && <ErrorAlert message={error} />}
        <PendingButton size='md' pending={saving} onClick={() => void save()}>
          {saving ? '保存しています' : '保存する'}
        </PendingButton>
      </Stack>
    </Stack>
  )
}
