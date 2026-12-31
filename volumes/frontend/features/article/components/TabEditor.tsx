import { useRef, useState } from 'react'

import { Modal, Stack, Text, UnstyledButton } from '@mantine/core'
import { useListState } from '@mantine/hooks'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { PendingButton } from '@/components/ui/PendingButton'
import { AddCircleIcon } from '@/components/ui/icons'
import { errorMessage } from '@/lib/format'

import { updateTabs } from '../api/tabs'

import { SortableTabs } from './SortableTabs'
import { TabContentsForm } from './TabContentsForm'
import classes from './TabEditor.module.css'

import type { Tab, TabInput } from '../api/types'

const NEW_TAB: TabInput = { id: null, name: '', fieldIds: [], sourceIds: [] }

function toInput({ id, name, fields, sources }: Tab): TabInput {
  return {
    id,
    name,
    fieldIds: fields.map((field) => field.id),
    sourceIds: sources.map((source) => source.id),
  }
}

interface Props {
  // いま出ているタブ。
  tabs: Tab[]
  opened: boolean
  onSave: (saved: Tab[]) => void
  onClose: () => void
}

export function TabEditor({ tabs, opened, onSave, onClose }: Props) {
  const [saving, setSaving] = useState(false)
  const [editing, setEditing] = useState<TabInput | null>(null)

  return (
    <Modal
      opened={opened}
      onClose={() => {
        if (!saving) onClose()
      }}
      onExitTransitionEnd={() => setEditing(null)}
      title={editing === null ? 'タブの編集' : 'タブの中身'}
      closeButtonProps={{ 'aria-label': '閉じる' }}
      centered
      classNames={{ root: classes.root, content: classes.content }}
      styles={{ title: { fontWeight: 600 } }}
    >
      <TabEditorBody
        tabs={tabs}
        editing={editing}
        onEdit={setEditing}
        saving={saving}
        onSavingChange={setSaving}
        onSave={onSave}
      />
    </Modal>
  )
}

interface BodyProps extends Pick<Props, 'tabs' | 'onSave'> {
  // 中身を決めているタブ。null なら、タブの一覧を出す。
  editing: TabInput | null
  onEdit: (tab: TabInput | null) => void
  saving: boolean
  onSavingChange: (saving: boolean) => void
}

// 閉じると Modal の中身ごと消えるので、保存しなかった変更が、次に開いたときに残らない。
function TabEditorBody({ tabs, editing, onEdit, saving, onSavingChange, onSave }: BodyProps) {
  const [shown, shownHandlers] = useListState(tabs)
  const [error, setError] = useState<string | null>(null)
  const bodyRef = useRef<HTMLDivElement>(null)

  const edit = (tab: TabInput | null) => {
    setError(null)
    onEdit(tab)
    // 押したボタンは消えるので、キーボードの位置と、送った位置を、次の画面の先頭に合わせる。
    bodyRef.current?.focus({ preventScroll: true })
    bodyRef.current?.closest('[role=dialog]')?.scrollTo(0, 0)
  }

  const save = async (inputs: TabInput[]) => {
    onSavingChange(true)
    setError(null)
    try {
      onSave(await updateTabs(inputs))
    } catch (error) {
      setError(`保存できませんでした: ${errorMessage(error)}`)
    } finally {
      onSavingChange(false)
    }
  }

  const saveContents = (saved: TabInput) => {
    const inputs = shown.map(toInput)
    void save(
      saved.id === null
        ? [...inputs, saved]
        : inputs.map((input) => (input.id === saved.id ? saved : input)),
    )
  }

  return (
    <div ref={bodyRef} tabIndex={-1} className={classes.body}>
      {editing === null ? (
        <Stack gap='sm'>
          <Text size='sm' c='dimmed'>
            名前を押すと、中身を変えられます。右のつまみを動かすと、順番が替わります。
          </Text>
          <div>
            <SortableTabs
              tabs={shown}
              onReorder={(from, to) => shownHandlers.reorder({ from, to })}
              onRemove={(id) => shownHandlers.filter((tab) => tab.id !== id)}
              onEdit={(tab) => edit(toInput(tab))}
            />
            <UnstyledButton
              className={`${classes.row} ${classes.add}`}
              onClick={() => edit(NEW_TAB)}
            >
              <span className={classes.icon}>
                <AddCircleIcon />
              </span>
              タブを追加する
            </UnstyledButton>
          </div>
          <Stack gap='sm' className={classes.footer}>
            {error !== null && <ErrorAlert message={error} />}
            <PendingButton size='md' pending={saving} onClick={() => void save(shown.map(toInput))}>
              {saving ? '保存しています' : '保存する'}
            </PendingButton>
          </Stack>
        </Stack>
      ) : (
        <TabContentsForm
          tab={editing}
          saving={saving}
          error={error}
          onSave={saveContents}
          onBack={() => edit(null)}
        />
      )}
    </div>
  )
}
