'use client'

import { useState } from 'react'

import {
  Checkbox,
  Divider,
  Group,
  Input,
  NativeSelect,
  NumberInput,
  Radio,
  Stack,
  Text,
  TextInput,
} from '@mantine/core'
import { useForm } from '@mantine/form'
import { useRouter } from 'next/navigation'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { LinkButton } from '@/components/ui/LinkButton'
import { PendingButton } from '@/components/ui/PendingButton'
import { errorMessage } from '@/lib/format'

import { createSource, updateSource } from '../api/sources'
import { FETCH_METHOD_LABELS, formatInterval } from '../lib/format'

import classes from './SourceForm.module.css'
import { TrialFetchPanel } from './TrialFetchPanel'

import type { FetchMethod, SearchAttribute, Source } from '../api/types'

const INTERVAL_OPTIONS = [30, 60, 120, 180, 360, 720, 1440]
const MIN_POINTS_LIMIT = 10_000

interface FormValues {
  name: string
  fetchMethod: FetchMethod
  url: string
  linkSelector: string
  searchQuery: string
  searchAttribute: SearchAttribute
  minPoints: number | string
  interval: string
  readArticlePages: boolean
  trending: boolean
  enabled: boolean
}

type FieldName = keyof FormValues

const TARGET_FIELDS: Record<FetchMethod, FieldName[]> = {
  rss: ['url'],
  html: ['url', 'linkSelector'],
  hacker_news: ['minPoints'],
}

function initialValues(source?: Source): FormValues {
  return {
    name: source?.name ?? '',
    fetchMethod: source?.fetchMethod ?? 'rss',
    url: source && source.fetchMethod !== 'hacker_news' ? source.url : '',
    linkSelector: source?.linkSelector ?? '',
    searchQuery: source?.searchQuery ?? '',
    searchAttribute: source?.searchAttribute ?? 'title',
    minPoints: source?.minPoints ?? '',
    interval: source?.fetchIntervalMinutes?.toString() ?? '',
    readArticlePages: source?.readArticlePages ?? true,
    trending: source?.trending ?? false,
    enabled: source?.enabled ?? true,
  }
}

function validateUrl(url: string): string | null {
  if (url.trim() === '') return 'URL を入力してください'
  if (!URL.canParse(url.trim()) || !/^https?:/i.test(url.trim())) {
    return 'http:// か https:// で始まる URL を入力してください'
  }
  return null
}

function validateLinkSelector(linkSelector: string): string | null {
  return linkSelector.trim() === '' ? '記事へのリンクのセレクターを入力してください' : null
}

function validateMinPoints(minPoints: number | string): string | null {
  const valid = Number.isInteger(minPoints) && Number(minPoints) >= 1
  return valid && Number(minPoints) <= MIN_POINTS_LIMIT
    ? null
    : `1から${MIN_POINTS_LIMIT}までの整数を入力してください`
}

function fetchTarget({
  fetchMethod,
  url,
  linkSelector,
  searchQuery,
  searchAttribute,
  minPoints,
}: FormValues) {
  if (fetchMethod === 'rss') return { url: url.trim() }
  if (fetchMethod === 'html') return { url: url.trim(), linkSelector: linkSelector.trim() }
  return { searchQuery: searchQuery.trim() || null, searchAttribute, minPoints: Number(minPoints) }
}

export function SourceForm({ source }: { source?: Source }) {
  const router = useRouter()
  const form = useForm<FormValues>({
    initialValues: initialValues(source),
    validate: {
      name: (name) => (name.trim() === '' ? '名前を入力してください' : null),
      url: (url, { fetchMethod }) => (fetchMethod === 'hacker_news' ? null : validateUrl(url)),
      linkSelector: (linkSelector, { fetchMethod }) =>
        fetchMethod === 'html' ? validateLinkSelector(linkSelector) : null,
      minPoints: (minPoints, { fetchMethod }) =>
        fetchMethod === 'hacker_news' ? validateMinPoints(minPoints) : null,
    },
  })
  const [saving, setSaving] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const { fetchMethod } = form.values
  const target = fetchTarget(form.values)

  const savedInterval = source?.fetchIntervalMinutes ?? null
  const intervalOptions =
    savedInterval === null || INTERVAL_OPTIONS.includes(savedInterval)
      ? INTERVAL_OPTIONS
      : [...INTERVAL_OPTIONS, savedInterval].sort((a, b) => a - b)

  const focusField = (name: FieldName) => form.getInputNode(name)?.focus()

  const validateTarget = () => {
    const invalid = TARGET_FIELDS[fetchMethod].filter((name) => form.validateField(name).hasError)
    if (invalid.length > 0) focusField(invalid[0])
    return invalid.length === 0
  }

  const submit = async ({ name, interval, readArticlePages, trending, enabled }: FormValues) => {
    setSaving(true)
    setError(null)
    try {
      const body = {
        name,
        ...target,
        fetchIntervalMinutes: interval === '' ? null : Number(interval),
        enabled,
        readArticlePages,
        trending,
      }
      await (source
        ? updateSource(source.id, body)
        : createSource({ fetchMethod, searchQuery: null, ...body }))
      router.push('/source')
    } catch (error) {
      setError(errorMessage(error))
      setSaving(false)
    }
  }

  return (
    <form
      noValidate
      onSubmit={form.onSubmit(
        (values) => void submit(values),
        (errors) => focusField(Object.keys(errors)[0] as FieldName),
      )}
    >
      <Stack gap='lg' maw={640}>
        <TextInput
          label='名前'
          required
          maxLength={100}
          autoComplete='off'
          classNames={{ input: classes.input }}
          {...form.getInputProps('name')}
        />
        {source ? (
          <Input.Wrapper label='取得方法' labelElement='div'>
            <Text size='sm'>{FETCH_METHOD_LABELS[fetchMethod]}</Text>
          </Input.Wrapper>
        ) : (
          <Radio.Group label='取得方法' {...form.getInputProps('fetchMethod')}>
            <Group mt='xs' gap='lg'>
              {Object.entries(FETCH_METHOD_LABELS).map(([value, label]) => (
                <Radio
                  key={value}
                  value={value}
                  label={label}
                  classNames={{ label: classes.choiceLabel }}
                />
              ))}
            </Group>
          </Radio.Group>
        )}
        {fetchMethod === 'hacker_news' ? (
          <>
            <TextInput
              label='検索語'
              description='空にすると、検索語で絞りません。空白で区切った語をすべて含む投稿を集めます。'
              maxLength={200}
              autoComplete='off'
              classNames={{ input: classes.input }}
              {...form.getInputProps('searchQuery')}
            />
            <NativeSelect
              label='検索語を探す場所'
              data={[
                { value: 'title', label: '投稿の題名' },
                { value: 'url', label: 'リンク先の URL' },
              ]}
              classNames={{ input: classes.input }}
              {...form.getInputProps('searchAttribute')}
            />
            <NumberInput
              label='ポイントの下限'
              description='このポイント以上の投稿だけを集めます。'
              placeholder='例: 300'
              required
              allowDecimal={false}
              allowNegative={false}
              clampBehavior='none'
              min={1}
              max={MIN_POINTS_LIMIT}
              classNames={{ input: classes.input }}
              {...form.getInputProps('minPoints')}
            />
          </>
        ) : (
          <TextInput
            label={fetchMethod === 'html' ? '一覧のページの URL' : 'URL'}
            type='url'
            inputMode='url'
            placeholder={
              fetchMethod === 'html'
                ? '例: https://example.com/news'
                : '例: https://example.com/feed.xml'
            }
            required
            maxLength={2000}
            classNames={{ input: classes.input }}
            {...form.getInputProps('url')}
          />
        )}
        {fetchMethod === 'html' && (
          <TextInput
            label='記事へのリンクのセレクター'
            description='一覧のページで、記事へのリンクだけに当てはまる CSS セレクターです。'
            placeholder='例: main li a:has(h3)'
            required
            maxLength={200}
            autoComplete='off'
            autoCapitalize='none'
            spellCheck={false}
            classNames={{ input: classes.input }}
            {...form.getInputProps('linkSelector')}
          />
        )}
        <TrialFetchPanel
          key={JSON.stringify(target)}
          target={{ fetchMethod, searchQuery: null, ...target }}
          validate={validateTarget}
        />
        <Divider />
        <NativeSelect
          label='取得間隔'
          classNames={{ input: classes.input }}
          {...form.getInputProps('interval')}
        >
          <option value=''>自動（投稿の頻度から決める）</option>
          {intervalOptions.map((minutes) => (
            <option key={minutes} value={minutes}>
              {formatInterval(minutes)}
            </option>
          ))}
        </NativeSelect>
        <Checkbox
          label='記事のページも読む'
          description='冒頭の文章か画像がないか、本文が短い新しい記事だけ、ページを1回読んで補います。'
          classNames={{ label: classes.choiceLabel }}
          {...form.getInputProps('readArticlePages', { type: 'checkbox' })}
        />
        <Checkbox
          label='トレンドの情報源'
          description='話題になってから記事が載るフィードなら入れます。公開から1日を過ぎた記事も、紙面に載ることがあります。'
          classNames={{ label: classes.choiceLabel }}
          {...form.getInputProps('trending', { type: 'checkbox' })}
        />
        <Checkbox
          label='有効にする'
          description='外すと休止し、集めた記事は残します。'
          classNames={{ label: classes.choiceLabel }}
          {...form.getInputProps('enabled', { type: 'checkbox' })}
        />
        {error !== null && (
          <ErrorAlert message={`${source ? '変更' : '登録'}できませんでした: ${error}`} />
        )}
        <Group gap='sm'>
          <PendingButton type='submit' className={classes.button} pending={saving}>
            {saving ? '保存しています' : source ? '変更する' : '登録する'}
          </PendingButton>
          <LinkButton
            href='/source'
            variant='subtle'
            c='var(--mantine-color-anchor)'
            className={classes.button}
          >
            キャンセル
          </LinkButton>
        </Group>
      </Stack>
    </form>
  )
}
