'use client'

import { useEffect, useRef, useState } from 'react'

import { Alert, FileInput, Group, Stack, Text, Title } from '@mantine/core'
import { useForm } from '@mantine/form'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { LinkButton } from '@/components/ui/LinkButton'
import { PendingButton } from '@/components/ui/PendingButton'
import { errorMessage } from '@/lib/format'

import { createOpmlImport } from '../api/opmlImports'

import classes from './OpmlImportForm.module.css'

import type { OpmlImport } from '../api/types'

const MAX_KILOBYTES = 500

function validateFile(file: File | null): string | null {
  if (file === null) return 'OPML ファイルを選んでください'
  return file.size > MAX_KILOBYTES * 1024
    ? `${MAX_KILOBYTES}KB以内のファイルを選んでください`
    : null
}

// File の text() は、UTF-8 でない文字を黙って置き換えるので、壊れた名前で登録してしまう。
async function readUtf8(file: File): Promise<string> {
  const bytes = await file.arrayBuffer()
  try {
    return new TextDecoder('utf-8', { fatal: true }).decode(bytes)
  } catch {
    throw new Error('ファイルの文字コードが UTF-8 ではありません')
  }
}

export function OpmlImportForm() {
  const form = useForm<{ file: File | null }>({
    initialValues: { file: null },
    validate: { file: validateFile },
  })
  const [importing, setImporting] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [result, setResult] = useState<OpmlImport | null>(null)
  const resultRef = useRef<HTMLDivElement>(null)

  useEffect(() => {
    if (result !== null) resultRef.current?.focus()
  }, [result])

  const submit = async (file: File) => {
    setImporting(true)
    setError(null)
    setResult(null)
    try {
      setResult(await createOpmlImport(await readUtf8(file)))
      form.reset()
    } catch (error) {
      setError(errorMessage(error))
    } finally {
      setImporting(false)
    }
  }

  return (
    <Stack gap='lg' maw={640}>
      <Text size='sm'>
        ほかの RSS リーダーから書き出した OPML ファイルの RSS と Atom
        を、まとめて情報源に登録します。フォルダの分け方は引き継ぎません。
      </Text>
      <form
        noValidate
        onSubmit={form.onSubmit(
          ({ file }) => {
            if (file !== null && !importing) void submit(file)
          },
          () => form.getInputNode('file')?.focus(),
        )}
      >
        <Stack gap='lg'>
          <FileInput
            label='OPML ファイル'
            description={`${MAX_KILOBYTES}KB、300件まで取り込めます。`}
            placeholder='ファイルを選ぶ'
            required
            accept='.opml,.xml'
            classNames={{ input: classes.input }}
            {...form.getInputProps('file')}
          />
          {error !== null && <ErrorAlert message={`取り込めませんでした: ${error}`} />}
          <Group gap='sm'>
            <PendingButton type='submit' className={classes.button} pending={importing}>
              {importing ? '取り込んでいます' : '取り込む'}
            </PendingButton>
            <LinkButton
              href='/source'
              variant='subtle'
              c='var(--mantine-color-anchor)'
              className={classes.button}
            >
              情報源の一覧へ
            </LinkButton>
          </Group>
        </Stack>
      </form>
      {result !== null && (
        <>
          <Alert
            ref={resultRef}
            tabIndex={-1}
            role='status'
            color={result.importedCount > 0 ? 'green' : 'yellow'}
            title={`${result.importedCount}件を登録し、${result.skipped.length}件を飛ばしました`}
          >
            {result.importedCount > 0 && '1分以内に、最初の取得を順に始めます。'}
          </Alert>
          {result.skipped.length > 0 && <SkippedFeeds feeds={result.skipped} />}
        </>
      )}
    </Stack>
  )
}

function SkippedFeeds({ feeds }: { feeds: OpmlImport['skipped'] }) {
  return (
    <section aria-labelledby='skipped-feeds'>
      <Title order={2} id='skipped-feeds'>
        飛ばしたフィード
      </Title>
      <ul className={classes.skipped}>
        {feeds.map(({ name, url, reason }, index) => (
          // eslint-disable-next-line @eslint-react/no-array-index-key -- 同じフィードが重複することがあり、並びは変わらない
          <li key={index} className={classes.feed}>
            <Text size='sm'>{name || '（名前なし）'}</Text>
            <Text size='xs' c='dimmed'>
              {url || '（URL なし）'}
            </Text>
            <Text size='sm'>{reason}</Text>
          </li>
        ))}
      </ul>
    </section>
  )
}
