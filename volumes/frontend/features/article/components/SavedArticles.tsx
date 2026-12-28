'use client'

import { Group } from '@mantine/core'

import { LinkButton } from '@/components/ui/LinkButton'
import { Notice } from '@/components/ui/Notice'
import { SavedIcon } from '@/components/ui/icons'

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
      <ArticlePages
        name='saved'
        label='あとで読む記事'
        layout={layout}
        toolbar={
          <Group justify='flex-end' mb='md'>
            <ArticleLayoutControl value={layout} onChange={setLayout} />
          </Group>
        }
        fetchPage={fetchPage}
        empty={
          <Notice
            title='あとで読む記事はありません'
            description='記事のしおりの印を押すと、ここに並びます'
            icon={<SavedIcon />}
          >
            <LinkButton href={ARTICLE_PATH}>すべての記事を見る</LinkButton>
          </Notice>
        }
      />
    </>
  )
}
