'use client'

import { Checkbox, Group, NativeSelect, Stack } from '@mantine/core'

import { fetchSources } from '@/features/source/api/sources'
import { usePolledData } from '@/lib/usePolledData'

import { fetchFields } from '../api/fields'
import { useArticleFilter } from '../hooks/useArticleFilter'
import { useArticleLayout } from '../hooks/useArticleLayout'
import { KIND_LABELS, KINDS, parseAsKind } from '../lib/kind'

import { ArticleLayoutControl } from './ArticleLayoutControl'
import { ArticleResults } from './ArticleResults'
import { ArticleSearch } from './ArticleSearch'
import { ItemSelect } from './ItemSelect'
import { ReadingKeys } from './ReadingKeys'

const REFRESH_INTERVAL_MS = 60_000

export function ArticleBrowser() {
  const [filter, setFilter] = useArticleFilter()
  const [layout, setLayout] = useArticleLayout()
  const { data: sources } = usePolledData(fetchSources, REFRESH_INTERVAL_MS)
  const { data: fields } = usePolledData(fetchFields, REFRESH_INTERVAL_MS)

  return (
    <>
      <ReadingKeys />
      <Stack component='search' aria-label='記事の絞り込み' gap='sm' mb='md'>
        <ArticleSearch
          query={filter.query}
          onSearch={(query) => void setFilter({ query: query === '' ? null : query })}
        />
        <Group gap='md' justify='space-between'>
          <ItemSelect
            label='情報源'
            missingLabel='削除された情報源'
            w={{ base: '100%', sm: 200 }}
            items={sources}
            value={filter.source}
            onChange={(source) => void setFilter({ source })}
          />
          <Group gap='sm' wrap='nowrap' w={{ base: '100%', sm: 'auto' }}>
            <NativeSelect
              aria-label='種類'
              flex={1}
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
              missingLabel='最近の記事にない分野'
              flex={1}
              items={fields}
              value={filter.field}
              onChange={(field) => void setFilter({ field })}
            />
          </Group>
          <Checkbox
            label='未読だけ'
            mr='auto'
            checked={filter.unread}
            onChange={(event) => void setFilter({ unread: event.target.checked })}
          />
          <ArticleLayoutControl value={layout} onChange={setLayout} />
        </Group>
      </Stack>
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
    </>
  )
}
