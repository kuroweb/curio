'use client'

import { fetchSources } from '@/features/source/api/sources'
import { usePolledData } from '@/lib/usePolledData'

import { useArticleFilter } from '../hooks/useArticleFilter'

import { ArticleResults } from './ArticleResults'

const REFRESH_INTERVAL_MS = 60_000

export function ArticleBrowser() {
  const [filter, setFilter] = useArticleFilter()
  const { data: sources } = usePolledData(fetchSources, REFRESH_INTERVAL_MS)
  const missingSource =
    filter.source !== null && !sources?.some((source) => source.id === filter.source)

  return (
    <>
      <search
        aria-label='記事の絞り込み'
        className='mb-4 flex flex-wrap items-center gap-x-6 gap-y-3'
      >
        <select
          aria-label='情報源'
          className='select w-full sm:w-64'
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
        </select>
        <label className='flex min-h-10 cursor-pointer items-center gap-2'>
          <input
            type='checkbox'
            className='checkbox checkbox-primary checkbox-sm'
            checked={filter.unread}
            onChange={(event) => void setFilter({ unread: event.target.checked })}
          />
          未読だけ
        </label>
      </search>
      <ArticleResults
        key={`${filter.source}-${filter.unread}`}
        sourceId={filter.source}
        unread={filter.unread}
        onClear={() => void setFilter(null)}
      />
    </>
  )
}
