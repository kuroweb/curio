import { useState } from 'react'

import { Anchor, Button, Group, Stack, Text } from '@mantine/core'
import Link from 'next/link'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { PendingButton } from '@/components/ui/PendingButton'
import { CheckIcon } from '@/components/ui/icons'
import { errorMessage } from '@/lib/format'

import { updateEditionFieldSetting } from '../api/editionFieldSetting'
import { isSameField, MAX_NAMES } from '../lib/editionField'

import classes from './EditionFieldSettingForm.module.css'

import type { EditionFieldSetting } from '../api/types'

interface Props {
  setting: EditionFieldSetting
  fieldNames: string[]
}

export function EditionFieldSettingForm({ setting, fieldNames }: Props) {
  const [names, setNames] = useState(setting.names)
  const [savedNames, setSavedNames] = useState(setting.names)
  const [saving, setSaving] = useState(false)
  const [saved, setSaved] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const changed = names.join('\n') !== savedNames.join('\n')
  const full = names.length >= MAX_NAMES
  // 名前を変えたり除外したりして、記事の分野にない名前も、外せるように並べる。
  const choices = [
    ...fieldNames,
    ...savedNames.filter((name) => !fieldNames.some((other) => isSameField(other, name))),
  ]

  const save = async () => {
    setSaving(true)
    setSaved(false)
    setError(null)
    try {
      const result = await updateEditionFieldSetting(names)
      setSavedNames(result.names)
      // 保存している間に付け外しした分を、消さない。
      setNames((current) => (current === names ? result.names : current))
      setSaved(true)
    } catch (error) {
      setError(`保存できませんでした: ${errorMessage(error)}`)
    } finally {
      setSaving(false)
    }
  }

  return (
    <Stack>
      {choices.length === 0 ? (
        <Text size='sm' c='dimmed'>
          記事の分野は、まだありません
        </Text>
      ) : (
        <div role='group' aria-labelledby='edition-field-setting' className={classes.fields}>
          {choices.map((name) => {
            const selected = names.some((other) => isSameField(other, name))
            return (
              <Button
                key={name}
                size='xs'
                variant={selected ? 'light' : 'default'}
                className={classes.field}
                leftSection={selected ? <CheckIcon /> : <span aria-hidden='true'>＋</span>}
                aria-pressed={selected}
                disabled={full && !selected}
                onClick={() =>
                  setNames(
                    selected
                      ? names.filter((other) => !isSameField(other, name))
                      : [...names, name],
                  )
                }
              >
                {name}
              </Button>
            )
          })}
        </div>
      )}
      {full && (
        <Text size='sm' c='dimmed'>
          指定できるのは{MAX_NAMES}個までです。ほかの分野を選ぶには、どれかを外してください
        </Text>
      )}
      <Text size='sm'>
        ここにない分野は、
        <Anchor component={Link} href='/article/field' inherit underline='always'>
          記事の分野
        </Anchor>
        の画面で追加できます。
      </Text>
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
