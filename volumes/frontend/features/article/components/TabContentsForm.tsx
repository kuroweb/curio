import { useId } from 'react'

import { Button, Group, Stack, Text, TextInput, Title } from '@mantine/core'
import { useForm } from '@mantine/form'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { PendingButton } from '@/components/ui/PendingButton'
import { CheckIcon } from '@/components/ui/icons'
import { fetchSources } from '@/features/source/api/sources'
import { usePolledData } from '@/lib/usePolledData'

import { fetchManagedFields } from '../api/managedFields'

import fieldClasses from './FieldManager.module.css'
import { FieldToggleButton } from './FieldToggleButton'
import classes from './TabEditor.module.css'

import type { TabInput } from '../api/types'

const REFRESH_INTERVAL_MS = 60_000

interface Props {
  tab: TabInput
  saving: boolean
  error: string | null
  onSave: (tab: TabInput) => void
  onBack: () => void
}

export function TabContentsForm({ tab, saving, error, onSave, onBack }: Props) {
  const fields = usePolledData(fetchManagedFields, REFRESH_INTERVAL_MS)
  const sources = usePolledData(fetchSources, REFRESH_INTERVAL_MS)
  const form = useForm({
    initialValues: tab,
    validate: {
      name: (name) => (name.trim() === '' ? 'タブの名前を入力してください' : null),
    },
  })
  const { fieldIds, sourceIds } = form.values

  // form 要素にすると、名前を入力して Enter を押しただけで、中身を選ぶ前に保存して閉じる。
  const submit = form.onSubmit(onSave, () => form.getInputNode('name')?.focus())

  return (
    <Stack gap='sm'>
      <TextInput
        label='名前'
        placeholder='例: 暮らし'
        autoComplete='off'
        classNames={{ input: fieldClasses.input }}
        {...form.getInputProps('name')}
      />
      <Text size='sm' c='dimmed'>
        選んだタグか情報源の、どれかに当たる記事を出します。
      </Text>
      <Choices
        label='タグ'
        items={fields.data?.filter(({ excluded }) => !excluded) ?? null}
        error={fields.error}
        onRetry={fields.refresh}
        selectedIds={fieldIds}
        onChange={(ids) => form.setFieldValue('fieldIds', ids)}
      />
      <Choices
        label='情報源'
        items={sources.data}
        error={sources.error}
        onRetry={sources.refresh}
        selectedIds={sourceIds}
        onChange={(ids) => form.setFieldValue('sourceIds', ids)}
      />
      <Stack gap='sm' className={classes.footer}>
        {error !== null && <ErrorAlert message={error} />}
        <Group gap='sm' wrap='nowrap'>
          <Button size='md' variant='default' disabled={saving} onClick={onBack}>
            戻る
          </Button>
          <PendingButton size='md' flex={1} pending={saving} onClick={() => submit()}>
            {saving ? '保存しています' : '保存する'}
          </PendingButton>
        </Group>
      </Stack>
    </Stack>
  )
}

interface ChoicesProps {
  label: string
  items: { id: number; name: string }[] | null
  error: string | null
  onRetry: () => Promise<void>
  selectedIds: number[]
  onChange: (ids: number[]) => void
}

function Choices({ label, items, error, onRetry, selectedIds, onChange }: ChoicesProps) {
  const titleId = useId()

  return (
    <>
      <Title order={3} id={titleId}>
        {label}
      </Title>
      {error !== null && (
        <ErrorAlert message={`${label}を読み込めません: ${error}`} onRetry={onRetry} />
      )}
      {items === null && error === null && <ListSkeleton />}
      {items?.length === 0 && <Text size='sm'>{label}はまだありません</Text>}
      {items !== null && items.length > 0 && (
        <Group role='group' aria-labelledby={titleId} gap='xs'>
          {items.map(({ id, name }) => {
            const selected = selectedIds.includes(id)
            return (
              <FieldToggleButton
                key={id}
                name={name}
                selected={selected}
                selectedMark={<CheckIcon />}
                onClick={() =>
                  onChange(
                    selected ? selectedIds.filter((other) => other !== id) : [...selectedIds, id],
                  )
                }
              />
            )
          })}
        </Group>
      )}
    </>
  )
}
