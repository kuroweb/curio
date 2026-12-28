'use client'

import { useEffect, useRef, useState } from 'react'

import { Alert, Button, Stack, Text, TextInput, Title } from '@mantine/core'
import { useForm } from '@mantine/form'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { ListSkeleton } from '@/components/ui/ListSkeleton'
import { PendingButton } from '@/components/ui/PendingButton'
import { errorMessage } from '@/lib/format'
import { usePolledData } from '@/lib/usePolledData'

import {
  deleteExcludedSite,
  fetchExcludedSiteDeletionPreview,
  fetchExcludedSites,
} from '../api/excludedSites'
import { fetchUnreadableSites } from '../api/unreadableSites'

import { ExcludeSiteDialog } from './ExcludeSiteDialog'
import classes from './ExcludedSites.module.css'
import { SiteRows } from './SiteRows'

import type { ExcludedSite, ExcludedSiteDeletionPreview } from '../api/types'

const REFRESH_INTERVAL_MS = 60_000
const UNREADABLE_SITES_SHOWN = 10

async function fetchSites(signal: AbortSignal) {
  const [excludedSites, unreadableSites] = await Promise.all([
    fetchExcludedSites(signal),
    fetchUnreadableSites(signal),
  ])
  return { excludedSites, unreadableSites }
}

export function ExcludedSites() {
  const { data, error: loadError, refresh } = usePolledData(fetchSites, REFRESH_INTERVAL_MS)
  const form = useForm({
    initialValues: { domain: '' },
    validate: {
      domain: (domain) => (domain.trim() === '' ? 'ドメインか URL を入力してください' : null),
    },
  })
  const [preview, setPreview] = useState<ExcludedSiteDeletionPreview | null>(null)
  const [opened, setOpened] = useState(false)
  const [checking, setChecking] = useState(false)
  const [pendingDomain, setPendingDomain] = useState<string | null>(null)
  const [allShown, setAllShown] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [result, setResult] = useState<string | null>(null)
  const resultRef = useRef<HTMLDivElement>(null)

  useEffect(() => {
    if (result !== null) resultRef.current?.focus()
  }, [result])

  const confirm = async (domain: string) => {
    setError(null)
    setResult(null)
    setPreview(await fetchExcludedSiteDeletionPreview(domain))
    setOpened(true)
  }

  const submit = async (domain: string) => {
    setChecking(true)
    try {
      await confirm(domain.trim())
    } catch (error) {
      form.setFieldError('domain', errorMessage(error))
      form.getInputNode('domain')?.focus()
    } finally {
      setChecking(false)
    }
  }

  const run = async (domain: string, failure: string, action: () => Promise<void>) => {
    setPendingDomain(domain)
    setError(null)
    try {
      await action()
    } catch (error) {
      setError(`${failure}: ${errorMessage(error)}`)
    } finally {
      setPendingDomain(null)
    }
  }

  const finish = async (message: string) => {
    await refresh()
    setResult(message)
  }

  const restore = async ({ id, domain }: ExcludedSite) => {
    setResult(null)
    await deleteExcludedSite(id)
    await finish(`${domain} の除外を外しました`)
  }

  const exclude = (domain: string) => {
    // 閉じる動きを待つと、押したボタンにフォーカスが戻り、結果の表示から外れる。
    setPreview(null)
    setOpened(false)
    form.reset()
    void finish(`${domain} を除外しました`)
  }

  const unreadableSites = data?.unreadableSites ?? []
  const shownSites = allShown ? unreadableSites : unreadableSites.slice(0, UNREADABLE_SITES_SHOWN)

  return (
    <Stack component='section' aria-labelledby='excluded-sites' gap='md' mt={48} maw={640}>
      <Title order={2} id='excluded-sites'>
        除外するサイト
      </Title>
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
      <form
        noValidate
        onSubmit={form.onSubmit(
          ({ domain }) => {
            if (!checking) void submit(domain)
          },
          () => form.getInputNode('domain')?.focus(),
        )}
      >
        <div className={classes.form}>
          <TextInput
            aria-label='除外するサイトのドメインか URL'
            placeholder='例: example.com'
            inputMode='url'
            maxLength={2000}
            autoComplete='off'
            autoCapitalize='none'
            spellCheck={false}
            className={classes.field}
            classNames={{ input: classes.input }}
            {...form.getInputProps('domain')}
          />
          <PendingButton type='submit' className={classes.button} pending={checking}>
            除外する
          </PendingButton>
        </div>
      </form>
      {error !== null && <ErrorAlert message={error} />}
      {loadError !== null && (
        <ErrorAlert message={`除外するサイトを読み込めません: ${loadError}`} onRetry={refresh} />
      )}
      {data === null && loadError === null && <ListSkeleton />}
      {data !== null && (
        <>
          {data.excludedSites.length === 0 ? (
            <Text size='sm' c='dimmed'>
              除外しているサイトはありません
            </Text>
          ) : (
            <SiteRows
              sites={data.excludedSites}
              action='除外を外す'
              actionLabel={(domain) => `${domain}の除外を外す`}
              pendingDomain={pendingDomain}
              onAction={(site) =>
                void run(site.domain, '除外を外せませんでした', () => restore(site))
              }
            />
          )}
          <Title order={3} mt='md'>
            記事のページを読めなかったサイト
          </Title>
          {unreadableSites.length === 0 ? (
            <Text size='sm' c='dimmed'>
              読めなかったサイトはありません
            </Text>
          ) : (
            <SiteRows
              sites={shownSites}
              action='除外する'
              actionLabel={(domain) => `${domain}を除外する`}
              pendingDomain={pendingDomain}
              onAction={({ domain }) =>
                void run(domain, '消える記事を調べられません', () => confirm(domain))
              }
            />
          )}
          {shownSites.length < unreadableSites.length && (
            <Button
              variant='subtle'
              className={classes.button}
              onClick={() => setAllShown(true)}
              style={{ alignSelf: 'center' }}
            >
              残りの{unreadableSites.length - shownSites.length}件も表示する
            </Button>
          )}
        </>
      )}
      {preview !== null && (
        <ExcludeSiteDialog
          preview={preview}
          opened={opened}
          onExclude={() => exclude(preview.domain)}
          onClose={() => setOpened(false)}
        />
      )}
    </Stack>
  )
}
