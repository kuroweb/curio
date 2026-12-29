import { useRef, useState } from 'react'

import { Button, CloseButton, Group, Stack, Text, TextInput } from '@mantine/core'
import { useForm } from '@mantine/form'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { PendingButton } from '@/components/ui/PendingButton'
import { errorMessage } from '@/lib/format'

import { updateEditionFieldSetting } from '../api/editionFieldSetting'
import {
  addedNamesError,
  isSameField,
  MAX_NAME_LENGTH,
  MAX_NAMES,
  mergeNames,
  splitNames,
} from '../lib/editionField'

import classes from './EditionFieldSettingForm.module.css'
import { FieldCandidates } from './FieldCandidates'

import type { EditionFieldSetting } from '../api/types'

export function EditionFieldSettingForm({ setting }: { setting: EditionFieldSetting }) {
  const [names, setNames] = useState(setting.names)
  const [savedNames, setSavedNames] = useState(setting.names)
  const form = useForm({ initialValues: { name: '' } })
  const [saving, setSaving] = useState(false)
  const [saved, setSaved] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const namesRef = useRef<HTMLDivElement>(null)
  const changed = names.join('\n') !== savedNames.join('\n')

  const change = (next: string[]) => {
    setNames(next)
    form.clearErrors()
  }

  const remove = (name: string) => change(names.filter((other) => !isSameField(other, name)))

  const addTyped = (): string[] | null => {
    const added = splitNames(form.values.name)
    const nameError = addedNamesError(names, added)
    if (nameError !== null) {
      form.setFieldError('name', nameError)
      form.getInputNode('name')?.focus()
      return null
    }
    const next = mergeNames(names, added)
    change(next)
    form.reset()
    return next
  }

  const save = async () => {
    form.clearErrors()
    // 「追加する」を押し忘れた名前を、保存したつもりのまま失わせない。
    const next = form.values.name.trim() === '' ? names : addTyped()
    if (next === null) return

    setSaving(true)
    setSaved(false)
    setError(null)
    try {
      const result = await updateEditionFieldSetting(next)
      setSavedNames(result.names)
      // 保存している間に足したり外したりした分を、消さない。
      setNames((current) => (current === next ? result.names : current))
      setSaved(true)
    } catch (error) {
      setError(`保存できませんでした: ${errorMessage(error)}`)
    } finally {
      setSaving(false)
    }
  }

  return (
    <Stack>
      <div ref={namesRef} role='group' aria-label='指定した分野' tabIndex={-1}>
        {names.length === 0 ? (
          <Text size='sm' c='dimmed'>
            まだ指定していません
          </Text>
        ) : (
          <ul className={classes.names}>
            {names.map((name) => (
              <li key={name} className={classes.name}>
                {name}
                <CloseButton
                  size='sm'
                  className={classes.remove}
                  aria-label={`${name} を外す`}
                  onClick={() => {
                    remove(name)
                    // 押したボタンが消えるので、キーボードの位置を残す。
                    namesRef.current?.focus()
                  }}
                />
              </li>
            ))}
          </ul>
        )}
      </div>
      <FieldCandidates
        names={names}
        full={names.length >= MAX_NAMES}
        onAdd={(name) => change(mergeNames(names, [name]))}
        onRemove={remove}
      />
      <form
        noValidate
        onSubmit={(event) => {
          event.preventDefault()
          if (addTyped() !== null) form.getInputNode('name')?.focus()
        }}
      >
        <TextInput
          label='ほかの分野を追加'
          description={`記事の分野にない名前も使えます。1つ${MAX_NAME_LENGTH}文字、全部で${MAX_NAMES}個までです。「、」で区切ると、まとめて追加できます。`}
          placeholder='例: 料理'
          autoComplete='off'
          classNames={{ input: classes.input }}
          inputContainer={(input) => (
            <div className={classes.add}>
              {input}
              <Button type='submit' variant='default' className={classes.button}>
                追加する
              </Button>
            </div>
          )}
          {...form.getInputProps('name')}
        />
      </form>
      {error !== null && <ErrorAlert message={error} />}
      <Group gap='sm'>
        <PendingButton className={classes.button} pending={saving} onClick={() => void save()}>
          {saving ? '保存しています' : '保存する'}
        </PendingButton>
        <Text role='status' size='sm'>
          {changed
            ? '変更はまだ保存していません'
            : saved && '保存しました。次に組む紙面から使います'}
        </Text>
      </Group>
    </Stack>
  )
}
