'use client'

import { useEffect, useRef, useState } from 'react'

import { Checkbox, Group, Stack } from '@mantine/core'

import { fetchSources } from '@/features/source/api/sources'
import { forgetSnapshots, forgetSwitchedLists, switchList } from '@/lib/returnPosition'
import { usePolledData } from '@/lib/usePolledData'

import { fetchTabs } from '../api/tabs'
import { useArticleFilter } from '../hooks/useArticleFilter'
import { useArticleLayout } from '../hooks/useArticleLayout'

import classes from './ArticleBrowser.module.css'
import { ArticleLayoutControl } from './ArticleLayoutControl'
import { ArticleResults } from './ArticleResults'
import { ArticleSearch } from './ArticleSearch'
import { ArticleTabs } from './ArticleTabs'
import { ItemSelect } from './ItemSelect'
import { ReadingKeys } from './ReadingKeys'
import { TabEditor } from './TabEditor'
import { TabSwipe } from './TabSwipe'

import type { Tab } from '../api/types'
import type { ArticleTabsHandle } from './ArticleTabs'

const REFRESH_INTERVAL_MS = 60_000

export function ArticleBrowser() {
  const [filter, setFilter] = useArticleFilter()
  const [layout, setLayout] = useArticleLayout()
  const { data: sources } = usePolledData(fetchSources, REFRESH_INTERVAL_MS)
  const { data: tabs, update: updateTabs } = usePolledData(fetchTabs, REFRESH_INTERVAL_MS)
  const [editing, setEditing] = useState(false)
  const [savedCount, setSavedCount] = useState(0)
  const tabsRef = useRef<ArticleTabsHandle>(null)
  const outsideTabs =
    tabs !== null && filter.tab !== null && !tabs.some(({ id }) => id === filter.tab)

  const listName = (tab: number | null) =>
    `articles-${filter.source}-${tab}-${filter.unread}-${filter.query}`

  const changeTab = (tab: number | null) => void setFilter({ tab }, { history: 'replace' })
  const switchTab = (tab: number | null) => {
    switchList(listName(tab))
    changeTab(tab)
  }

  // 前に見ていたタブを覚えておくのは、同じ絞り込みで、この画面を開いている間だけにする。
  useEffect(() => forgetSwitchedLists, [filter.source, filter.unread, filter.query])

  const showSaved = (saved: Tab[]) => {
    updateTabs(() => saved)
    // 前に読んだ一覧は、変える前の中身で集めたものなので、使わずに読み直す。
    forgetSnapshots()
    setSavedCount((count) => count + 1)
    // 見ているタブを消したら、0件の一覧に残さず「すべて」へ移す。
    if (!saved.some(({ id }) => id === filter.tab)) changeTab(null)
    setEditing(false)
  }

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
      </div>
    </Stack>
  )

  return (
    <>
      <ReadingKeys />
      <ArticleTabs
        ref={tabsRef}
        tabs={tabs}
        value={filter.tab}
        outsideTabs={outsideTabs}
        onChange={switchTab}
        onEdit={() => setEditing(true)}
        filters={filters}
      >
        <TabSwipe
          tabIds={[null, ...(tabs ?? []).map(({ id }) => id)]}
          value={filter.tab}
          onChange={switchTab}
          onDrag={(ratio) => tabsRef.current?.follow(ratio)}
          onRelease={(switched) => tabsRef.current?.settle(switched)}
        >
          <ArticleResults
            key={`${listName(filter.tab)}-${savedCount}`}
            name={listName(filter.tab)}
            query={filter.query}
            sourceId={filter.source}
            tabId={filter.tab}
            unread={filter.unread}
            layout={layout}
            scrollToListTop={() => tabsRef.current?.scrollToListTop()}
            onClear={() => void setFilter(null)}
          />
        </TabSwipe>
      </ArticleTabs>
      {tabs !== null && (
        <TabEditor
          tabs={tabs}
          opened={editing}
          onSave={showSaved}
          onClose={() => setEditing(false)}
        />
      )}
    </>
  )
}
