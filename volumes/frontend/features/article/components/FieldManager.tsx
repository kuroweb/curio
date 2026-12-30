'use client'

import type { ReactNode } from 'react'
import { useEffect, useRef, useState } from 'react'

import { Alert, Button, Stack, Text, TextInput, Title } from '@mantine/core'
import { useForm } from '@mantine/form'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { PendingButton } from '@/components/ui/PendingButton'
import { errorMessage } from '@/lib/format'
import { usePolledData } from '@/lib/usePolledData'

import { fetchFieldTabs } from '../api/fieldTabSetting'
import { createField, fetchManagedFields, updateField } from '../api/managedFields'

import classes from './FieldManager.module.css'
import { FieldTabSettingForm } from './FieldTabSettingForm'
import { RenameFieldDialog } from './RenameFieldDialog'

import type { ManagedField } from '../api/types'

const REFRESH_INTERVAL_MS = 60_000

export function FieldManager() {
  const { data, error: loadError, refresh } = usePolledData(fetchManagedFields, REFRESH_INTERVAL_MS)
  const tabs = usePolledData(fetchFieldTabs, REFRESH_INTERVAL_MS)
  const form = useForm({
    initialValues: { name: '' },
    validate: {
      name: (name) => (name.trim() === '' ? '分野の名前を入力してください' : null),
    },
  })
  const [adding, setAdding] = useState(false)
  const [renaming, setRenaming] = useState<ManagedField | null>(null)
  const [opened, setOpened] = useState(false)
  const [pendingId, setPendingId] = useState<number | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [result, setResult] = useState<string | null>(null)
  const resultRef = useRef<HTMLDivElement>(null)

  useEffect(() => {
    if (result !== null) resultRef.current?.focus()
  }, [result])

  const clearMessages = () => {
    setError(null)
    setResult(null)
    form.clearErrors()
  }

  const finish = async (message: string) => {
    await Promise.all([refresh(), tabs.refresh()])
    setResult(message)
  }

  const add = async (input: string) => {
    if (adding) return
    setAdding(true)
    clearMessages()
    try {
      const { name } = await createField(input)
      form.reset()
      await finish(`「${name}」を追加しました`)
    } catch (error) {
      form.setFieldError('name', errorMessage(error))
      form.getInputNode('name')?.focus()
    } finally {
      setAdding(false)
    }
  }

  const setExcluded = async ({ id, name }: ManagedField, excluded: boolean) => {
    if (pendingId !== null) return
    setPendingId(id)
    clearMessages()
    try {
      await updateField(id, { excluded })
      await finish(excluded ? `「${name}」を除外しました` : `「${name}」を戻しました`)
    } catch (error) {
      setError(`${excluded ? '除外できませんでした' : '戻せませんでした'}: ${errorMessage(error)}`)
    } finally {
      setPendingId(null)
    }
  }

  const openRename = (field: ManagedField) => {
    clearMessages()
    setRenaming(field)
    setOpened(true)
  }

  const completeRename = (message: string) => {
    // 閉じる動きを待つと、押したボタンにフォーカスが戻り、結果の表示から外れる。
    setRenaming(null)
    setOpened(false)
    void finish(message)
  }

  return (
    <Stack maw={640}>
      {result !== null && (
        <Alert
          ref={resultRef}
          tabIndex={-1}
          role='status'
          color='green'
          withCloseButton
          closeButtonLabel='閉じる'
          onClose={() => setResult(null)}
          style={{ overflowWrap: 'anywhere' }}
        >
          {result}
        </Alert>
      )}
      <Text size='sm' c='dimmed'>
        記事の内容に合わせて、自動で付けるラベルです。合う分野がない記事が増えると、新しい分野も自動で加わります。名前を変えたり除外したりしても、紙面で重視する分野は変わりません。
      </Text>
      <form
        noValidate
        onSubmit={form.onSubmit(
          ({ name }) => void add(name),
          () => form.getInputNode('name')?.focus(),
        )}
      >
        <div className={classes.form}>
          <TextInput
            aria-label='追加する分野の名前'
            placeholder='例: 料理'
            autoComplete='off'
            className={classes.field}
            classNames={{ input: classes.input }}
            {...form.getInputProps('name')}
          />
          <PendingButton type='submit' className={classes.button} pending={adding}>
            追加する
          </PendingButton>
        </div>
      </form>
      {error !== null && <ErrorAlert message={error} />}
      {loadError !== null && (
        <ErrorAlert message={`分野を読み込めません: ${loadError}`} onRetry={refresh} />
      )}
      {data === null && loadError === null && <ListSkeleton />}
      {data !== null && (
        <>
          <FieldRows
            label='分野'
            empty='分野はまだありません'
            fields={data.filter(({ excluded }) => !excluded)}
            action={(field) => (
              <>
                <Button
                  variant='default'
                  size='xs'
                  className={classes.button}
                  aria-label={`${field.name}の名前を変更`}
                  onClick={() => openRename(field)}
                >
                  名前を変更
                </Button>
                <PendingButton
                  variant='default'
                  size='xs'
                  className={classes.button}
                  aria-label={`${field.name}を除外する`}
                  pending={pendingId === field.id}
                  onClick={() => void setExcluded(field, true)}
                >
                  除外
                </PendingButton>
              </>
            )}
          />
          <Title order={2} mt='lg'>
            除外した分野
          </Title>
          <Text size='sm' c='dimmed'>
            記事のラベルと絞り込みに出さず、これからの記事にも付けません。
          </Text>
          <FieldRows
            label='除外した分野'
            empty='除外した分野はありません'
            fields={data.filter(({ excluded }) => excluded)}
            action={(field) => (
              <PendingButton
                variant='default'
                size='xs'
                className={classes.button}
                aria-label={`${field.name}を戻す`}
                pending={pendingId === field.id}
                onClick={() => void setExcluded(field, false)}
              >
                戻す
              </PendingButton>
            )}
          />
          <Title order={2} mt='lg' id='field-tab-setting'>
            タブに出す分野
          </Title>
          <Text size='sm' c='dimmed'>
            「すべての記事」のタブに、選んだ順に出します。順番を変えるときは、外して選び直します。1つも選ばなければ、絞り込みに出る分野をすべて出します。
          </Text>
          {tabs.error !== null && (
            <ErrorAlert
              message={`タブに出す分野を読み込めません: ${tabs.error}`}
              onRetry={tabs.refresh}
            />
          )}
          {tabs.data === null && tabs.error === null && <ListSkeleton />}
          {tabs.data !== null && (
            <FieldTabSettingForm
              fields={data.filter(({ excluded }) => !excluded)}
              savedTabs={tabs.data}
              onSave={(saved) => tabs.update(() => saved)}
            />
          )}
        </>
      )}
      {renaming !== null && (
        <RenameFieldDialog
          field={renaming}
          opened={opened}
          onRename={completeRename}
          onClose={() => setOpened(false)}
        />
      )}
    </Stack>
  )
}

interface RowsProps {
  label: string
  empty: string
  fields: ManagedField[]
  action: (field: ManagedField) => ReactNode
}

function FieldRows({ label, empty, fields, action }: RowsProps) {
  if (fields.length === 0) return <Text size='sm'>{empty}</Text>

  return (
    <ul aria-label={label} className={classes.rows}>
      {fields.map((field) => (
        <li key={field.id} className={classes.row}>
          <div className={classes.name}>
            {field.name}
            {!field.active && !field.excluded && (
              <Text size='xs' c='dimmed'>
                最近の記事にないので、絞り込みに出ません
              </Text>
            )}
          </div>
          <Text size='sm' c='dimmed' className={classes.count}>
            {field.articleCount}件
          </Text>
          {action(field)}
        </li>
      ))}
    </ul>
  )
}
