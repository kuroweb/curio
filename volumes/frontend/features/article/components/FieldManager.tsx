'use client'

import { useEffect, useRef, useState } from 'react'

import { Alert, Stack } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { PendingButton } from '@/components/ui/PendingButton'
import { errorMessage } from '@/lib/format'
import { usePolledData } from '@/lib/usePolledData'

import { excludeField, fetchManagedFields, restoreField } from '../api/managedFields'

import { FieldDialog } from './FieldDialog'
import classes from './FieldManager.module.css'
import { FieldMenu } from './FieldMenu'
import { FieldSection } from './FieldSection'

import type { ManagedField } from '../api/types'
import type { FieldAction } from './FieldDialog'

const REFRESH_INTERVAL_MS = 60_000

export function FieldManager() {
  const { data, error: loadError, refresh } = usePolledData(fetchManagedFields, REFRESH_INTERVAL_MS)
  const [action, setAction] = useState<FieldAction | null>(null)
  const [opened, setOpened] = useState(false)
  const [pendingId, setPendingId] = useState<number | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [result, setResult] = useState<string | null>(null)
  const resultRef = useRef<HTMLDivElement>(null)

  useEffect(() => {
    if (result !== null) resultRef.current?.focus()
  }, [result])

  const finish = async (message: string) => {
    await refresh()
    setResult(message)
  }

  const run = async (id: number, failure: string, action: () => Promise<void>, message: string) => {
    if (pendingId !== null) return
    setPendingId(id)
    setError(null)
    setResult(null)
    try {
      await action()
      await finish(message)
    } catch (error) {
      setError(`${failure}: ${errorMessage(error)}`)
    } finally {
      setPendingId(null)
    }
  }

  const exclude = ({ id, name }: ManagedField) =>
    void run(
      id,
      '外せませんでした',
      () => excludeField(id),
      `「${name}」を外しました。「外した分野」から戻せます`,
    )

  const restore = ({ id, name }: ManagedField) =>
    void run(id, '戻せませんでした', () => restoreField(id), `「${name}」を戻しました`)

  const open = (action: FieldAction) => {
    setError(null)
    setResult(null)
    setAction(action)
    setOpened(true)
  }

  const complete = (message: string) => {
    // 閉じる動きを待つと、押したボタンにフォーカスが戻り、結果の表示から外れる。
    setAction(null)
    setOpened(false)
    void finish(message)
  }

  const fields = data ?? []
  const menu = (field: ManagedField) => (
    <FieldMenu
      field={field}
      pending={pendingId === field.id}
      mergeable={fields.some(({ id, state }) => id !== field.id && state !== 'excluded')}
      onRename={() => open({ kind: 'rename', field })}
      onMerge={() => open({ kind: 'merge', field, intoId: null })}
      onExclude={() => exclude(field)}
    />
  )

  return (
    <Stack gap='xl' maw={640}>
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
      {error !== null && <ErrorAlert message={error} />}
      {loadError !== null && (
        <ErrorAlert message={`分野を読み込めません: ${loadError}`} onRetry={refresh} />
      )}
      {data === null && loadError === null && <ListSkeleton />}
      {data !== null && (
        <>
          <FieldSection
            title='使っている分野'
            description='30日以内の記事に付いている分野です。LLM はこの中から選び、合うものがなければ新しい分野を足します。'
            empty='使っている分野はありません'
            fields={fields.filter(({ state }) => state === 'active')}
            action={menu}
          />
          <FieldSection
            title='最近の記事にない分野'
            description='30日以内の記事に付いていないので、絞り込みには出ません。当てはまる記事がまた増えると、使っている分野に戻ります。'
            empty='最近の記事にない分野はありません'
            fields={fields.filter(({ state }) => state === 'inactive')}
            limit={10}
            action={menu}
          />
          <FieldSection
            title='外した分野'
            description='記事のラベルにも絞り込みにも出さず、これからの記事にも付けません。戻すと、前に付いていた記事にも、分野がまだ2つなければまた付きます。'
            empty='外した分野はありません'
            fields={fields.filter(({ state }) => state === 'excluded')}
            limit={10}
            action={(field) => (
              <PendingButton
                variant='default'
                size='xs'
                className={classes.button}
                aria-label={`${field.name}を戻す`}
                pending={pendingId === field.id}
                onClick={() => restore(field)}
              >
                戻す
              </PendingButton>
            )}
          />
        </>
      )}
      {action !== null && (
        <FieldDialog
          action={action}
          fields={fields}
          opened={opened}
          onActionChange={setAction}
          onComplete={complete}
          onClose={() => setOpened(false)}
        />
      )}
    </Stack>
  )
}
