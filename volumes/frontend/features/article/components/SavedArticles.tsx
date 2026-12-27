'use client'

import { Group } from '@mantine/core'

import { LinkButton } from '@/components/ui/LinkButton'
import { Notice } from '@/components/ui/Notice'

import { fetchSavedArticles } from '../api/savedArticles'
import { useArticleLayout } from '../hooks/useArticleLayout'
import { ARTICLE_PATH } from '../lib/path'

import { ArticleLayoutControl } from './ArticleLayoutControl'
import { ArticlePages } from './ArticlePages'
import { ReadingKeys } from './ReadingKeys'

function fetchPage(cursor: string | undefined, signal: AbortSignal) {
  return fetchSavedArticles({ cursor }, signal)
}

export function SavedArticles() {
  const [layout, setLayout] = useArticleLayout()

  return (
    <>
      <ReadingKeys />
      <Group justify='flex-end' mb='md'>
        <ArticleLayoutControl value={layout} onChange={setLayout} />
      </Group>
      <ArticlePages
        name='saved'
        label='あとで読む記事'
        layout={layout}
        fetchPage={fetchPage}
        empty={
          <Notice title='「あとで読む」に入れた記事はありません'>
            <LinkButton href={ARTICLE_PATH}>すべての記事を見る</LinkButton>
          </Notice>
        }
      />
    </>
  )
}
