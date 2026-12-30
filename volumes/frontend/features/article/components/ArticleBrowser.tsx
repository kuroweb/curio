'use client'

import { useRef, useState } from 'react'

import { Checkbox, Group, Stack } from '@mantine/core'

import { fetchSources } from '@/features/source/api/sources'
import { usePolledData } from '@/lib/usePolledData'

import { fetchFieldTabs } from '../api/fieldTabSetting'
import { fetchFields } from '../api/fields'
import { useArticleFilter } from '../hooks/useArticleFilter'
import { useArticleLayout } from '../hooks/useArticleLayout'

import classes from './ArticleBrowser.module.css'
import { ArticleLayoutControl } from './ArticleLayoutControl'
import { ArticleResults } from './ArticleResults'
import { ArticleSearch } from './ArticleSearch'
import { FieldSwipe } from './FieldSwipe'
import { FieldTabEditor } from './FieldTabEditor'
import { FieldTabs } from './FieldTabs'
import { ItemSelect } from './ItemSelect'
import { ReadingKeys } from './ReadingKeys'

import type { FieldTabsHandle } from './FieldTabs'

const REFRESH_INTERVAL_MS = 60_000

export function ArticleBrowser() {
  const [filter, setFilter] = useArticleFilter()
  const [layout, setLayout] = useArticleLayout()
  const { data: sources } = usePolledData(fetchSources, REFRESH_INTERVAL_MS)
  const { data: fields } = usePolledData(fetchFields, REFRESH_INTERVAL_MS)
  const { data: tabs, update: updateTabs } = usePolledData(fetchFieldTabs, REFRESH_INTERVAL_MS)
  const [editing, setEditing] = useState(false)
  const tabsRef = useRef<FieldTabsHandle>(null)
  const tabFields = tabs?.length === 0 ? fields : tabs
  const outsideTabs =
    tabFields !== null && filter.field !== null && !tabFields.some(({ id }) => id === filter.field)

  const changeField = (field: number | null) => void setFilter({ field }, { history: 'replace' })

  const filters = (
    <Stack component='search' aria-label='記事の絞り込み' gap='sm' className={classes.panel}>
      <Group gap='sm' wrap='nowrap' className={classes.group}>
        <ArticleSearch
          query={filter.query}
          onSearch={(query) => void setFilter({ query: query === '' ? null : query })}
        />
        <ArticleLayoutControl value={layout} onChange={setLayout} />
      </Group>
      <div className={`${classes.group} ${classes.filters}`}>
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
        <ItemSelect
          visibleFrom='sm'
          label='タグ'
          missingLabel='一覧にないタグ'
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
        ref={tabsRef}
        fields={tabFields}
        value={filter.field}
        outsideTabs={outsideTabs}
        onChange={changeField}
        onEdit={() => setEditing(true)}
        filters={filters}
      >
        <FieldSwipe
          fieldIds={[null, ...(tabFields ?? []).map(({ id }) => id)]}
          value={filter.field}
          onChange={changeField}
          onDrag={(ratio) => tabsRef.current?.follow(ratio)}
          onRelease={(switched) => tabsRef.current?.settle(switched)}
        >
          <ArticleResults
            key={`${filter.source}-${filter.field}-${filter.unread}-${filter.query}`}
            query={filter.query}
            sourceId={filter.source}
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
