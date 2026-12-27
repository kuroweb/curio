'use client'

import { Checkbox, Group, NativeSelect, Stack } from '@mantine/core'

import { fetchSources } from '@/features/source/api/sources'
import { usePolledData } from '@/lib/usePolledData'

import { useArticleFilter } from '../hooks/useArticleFilter'
import { useArticleLayout } from '../hooks/useArticleLayout'

import { ArticleLayoutControl } from './ArticleLayoutControl'
import { ArticleResults } from './ArticleResults'
import { ArticleSearch } from './ArticleSearch'
import { ReadingKeys } from './ReadingKeys'

const REFRESH_INTERVAL_MS = 60_000

export function ArticleBrowser() {
  const [filter, setFilter] = useArticleFilter()
  const [layout, setLayout] = useArticleLayout()
  const { data: sources } = usePolledData(fetchSources, REFRESH_INTERVAL_MS)
  const missingSource =
    filter.source !== null && !sources?.some((source) => source.id === filter.source)

  return (
    <>
      <ReadingKeys />
      <Stack component='search' aria-label='記事の絞り込み' gap='sm' mb='md'>
        <ArticleSearch
          query={filter.query}
          onSearch={(query) => void setFilter({ query: query === '' ? null : query })}
        />
        <Group gap='md' justify='space-between'>
          <NativeSelect
            aria-label='情報源'
            w={{ base: '100%', sm: 240 }}
            value={filter.source ?? ''}
            onChange={(event) =>
              void setFilter({
                source: event.target.value === '' ? null : Number(event.target.value),
              })
            }
          >
            <option value=''>すべての情報源</option>
            {missingSource && (
              <option value={filter.source ?? ''}>
                {sources === null ? '読み込み中' : '削除された情報源'}
              </option>
            )}
            {sources?.map((source) => (
              <option key={source.id} value={source.id}>
                {source.name}
              </option>
            ))}
          </NativeSelect>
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
        key={`${filter.source}-${filter.unread}-${filter.query}`}
        query={filter.query}
        sourceId={filter.source}
        unread={filter.unread}
        layout={layout}
        onClear={() => void setFilter(null)}
      />
    </>
  )
}
