'use client'

import { useRef, useState } from 'react'
import type { MouseEvent } from 'react'

import { ActionIcon, Checkbox, Group, Indicator, NativeSelect, Stack } from '@mantine/core'

import { SlidersIcon } from '@/components/ui/icons'
import { fetchSources } from '@/features/source/api/sources'
import { readSnapshot, useSnapshot } from '@/lib/returnPosition'
import { usePolledData } from '@/lib/usePolledData'

import { fetchFieldTabs } from '../api/fieldTabSetting'
import { fetchFields } from '../api/fields'
import { useArticleFilter } from '../hooks/useArticleFilter'
import { useArticleLayout } from '../hooks/useArticleLayout'
import { KIND_LABELS, KINDS, parseAsKind } from '../lib/kind'

import classes from './ArticleBrowser.module.css'
import { ArticleLayoutControl } from './ArticleLayoutControl'
import { ArticleResults } from './ArticleResults'
import { ArticleSearch } from './ArticleSearch'
import { FieldSwipe } from './FieldSwipe'
import { FieldTabEditor } from './FieldTabEditor'
import { FieldTabs } from './FieldTabs'
import { ItemSelect } from './ItemSelect'
import { ReadingKeys } from './ReadingKeys'

const REFRESH_INTERVAL_MS = 60_000
const FILTERS = 'article-filters'

export function ArticleBrowser() {
  const [filter, setFilter] = useArticleFilter()
  const [layout, setLayout] = useArticleLayout()
  const { data: sources } = usePolledData(fetchSources, REFRESH_INTERVAL_MS)
  const { data: fields } = usePolledData(fetchFields, REFRESH_INTERVAL_MS)
  const { data: tabs, update: updateTabs } = usePolledData(fetchFieldTabs, REFRESH_INTERVAL_MS)
  const [editing, setEditing] = useState(false)
  const tabFields = tabs?.length === 0 ? fields : tabs
  const outsideTabs =
    tabFields !== null && filter.field !== null && !tabFields.some(({ id }) => id === filter.field)
  const [opened, setOpened] = useState(() => readSnapshot<boolean>(FILTERS) ?? false)
  useSnapshot(FILTERS, opened)
  const filtersRef = useRef<HTMLDivElement>(null)
  // タブにある分野は、畳んでいてもタブで分かるので数えない。
  const activeCount = [
    filter.query !== '',
    filter.unread,
    filter.source !== null,
    filter.kind !== null,
    outsideTabs,
  ].filter(Boolean).length

  // 読み進めて欄が画面の上に外れていれば、閉じずに、欄のある先頭へ戻す。
  const toggle = (event: MouseEvent<HTMLButtonElement>) => {
    const filtersBottom = filtersRef.current?.getBoundingClientRect().bottom ?? 0
    const outOfView = filtersBottom < event.currentTarget.getBoundingClientRect().bottom
    if (outOfView) window.scrollTo(0, 0)
    setOpened(outOfView || !opened)
  }

  const changeField = (field: number | null) => void setFilter({ field }, { history: 'replace' })

  const filterButton = (
    <Indicator
      hiddenFrom='sm'
      label={activeCount}
      size={16}
      offset={6}
      disabled={activeCount === 0}
    >
      <ActionIcon
        size={44}
        variant={activeCount > 0 ? 'light' : 'default'}
        aria-label={
          activeCount > 0 ? `検索と絞り込み（絞り込み中 ${activeCount}）` : '検索と絞り込み'
        }
        aria-expanded={opened}
        aria-controls={FILTERS}
        onClick={toggle}
      >
        <SlidersIcon />
      </ActionIcon>
    </Indicator>
  )

  const filters = (
    <Stack
      component='search'
      ref={filtersRef}
      id={FILTERS}
      aria-label='記事の絞り込み'
      gap='sm'
      className={classes.panel}
      data-opened={opened || undefined}
    >
      <Group gap='sm' wrap='nowrap'>
        <ArticleSearch
          query={filter.query}
          onSearch={(query) => void setFilter({ query: query === '' ? null : query })}
        />
        <ArticleLayoutControl value={layout} onChange={setLayout} />
      </Group>
      <div className={classes.filters}>
        <Checkbox
          label='未読だけ'
          classNames={{ label: classes.checkLabel }}
          checked={filter.unread}
          onChange={(event) => void setFilter({ unread: event.target.checked })}
        />
        <ItemSelect
          label='情報源'
          missingLabel='削除された情報源'
          items={sources}
          value={filter.source}
          onChange={(source) => void setFilter({ source })}
        />
        <NativeSelect
          aria-label='種類'
          value={filter.kind ?? ''}
          onChange={(event) => void setFilter({ kind: parseAsKind.parse(event.target.value) })}
        >
          <option value=''>すべての種類</option>
          {KINDS.map((kind) => (
            <option key={kind} value={kind}>
              {KIND_LABELS[kind]}
            </option>
          ))}
        </NativeSelect>
        <ItemSelect
          label='分野'
          missingLabel='一覧にない分野'
          items={fields}
          value={filter.field}
          onChange={(field) => void setFilter({ field })}
        />
      </div>
    </Stack>
  )

  return (
    <>
      <ReadingKeys />
      <FieldTabs
        fields={tabFields}
        value={filter.field}
        outsideTabs={outsideTabs}
        onChange={changeField}
        onEdit={() => setEditing(true)}
        action={filterButton}
        filters={filters}
      >
        <FieldSwipe
          fieldIds={[null, ...(tabFields ?? []).map(({ id }) => id)]}
          value={filter.field}
          onChange={changeField}
        >
          <ArticleResults
            key={`${filter.source}-${filter.kind}-${filter.field}-${filter.unread}-${filter.query}`}
            query={filter.query}
            sourceId={filter.source}
            kind={filter.kind}
            fieldId={filter.field}
            unread={filter.unread}
            layout={layout}
            onClear={() => void setFilter(null)}
          />
        </FieldSwipe>
      </FieldTabs>
      {tabFields !== null && (
        <FieldTabEditor
          fields={tabFields}
          opened={editing}
          onSave={(saved) => {
            updateTabs(() => saved)
            setEditing(false)
          }}
          onClose={() => setEditing(false)}
        />
      )}
    </>
  )
}
