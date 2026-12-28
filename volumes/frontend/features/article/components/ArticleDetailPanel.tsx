'use client'

import { useCallback } from 'react'

import { Box } from '@mantine/core'
import { notFound, useRouter } from 'next/navigation'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { LinkButton } from '@/components/ui/LinkButton'
import { wasOpenedFromPage } from '@/lib/returnPosition'
import { usePolledData } from '@/lib/usePolledData'

import { fetchArticle } from '../api/articles'
import { useTranslation } from '../hooks/useTranslation'
import { ARTICLE_PATH, articlePath } from '../lib/path'

import { ArticleContents } from './ArticleContents'
import { ArticleDetailSkeleton } from './ArticleDetailSkeleton'
import { ArticleDetailView } from './ArticleDetailView'
import { ArticleToolbar } from './ArticleToolbar'
import { OriginalLink } from './OriginalLink'

import type { ChangeArticle } from '../lib/change'

const REFRESH_INTERVAL_MS = 60_000

export function ArticleDetailPanel({ id }: { id: string }) {
  const router = useRouter()
  // 読み込み中と、記事がないことを見分けられるよう、包んで持つ。
  const load = useCallback(
    async (signal: AbortSignal) => ({ article: await fetchArticle(id, signal) }),
    [id],
  )
  const { data, error, refresh, update } = usePolledData(load, REFRESH_INTERVAL_MS, `article-${id}`)
  // 記事のあとに読み込むと、訳のある記事でも、先に原文が出てから日本語に替わる。
  const translation = useTranslation(Number(id))
  if (data?.article === null) notFound()

  const changeArticle: ChangeArticle = (_, change) =>
    update(({ article }) => ({ article: article && { ...article, ...change } }))

  return (
    <Box maw={720} mx='auto'>
      <ArticleToolbar>
        <LinkButton
          href={ARTICLE_PATH}
          variant='default'
          size='sm'
          leftSection={<span aria-hidden='true'>←</span>}
          onClick={(event) => {
            // 開いた画面に、元の位置のまま戻る。直接開いた記事には、戻る画面がない。
            if (event.metaKey || event.ctrlKey || event.shiftKey) return
            if (!wasOpenedFromPage(articlePath(Number(id)))) return
            event.preventDefault()
            router.back()
          }}
        >
          戻る
        </LinkButton>
        {/<h[1-6]>/.test(data?.article?.body ?? '') && <ArticleContents />}
        {data?.article && <OriginalLink url={data.article.url} />}
      </ArticleToolbar>
      {error !== null && (
        <ErrorAlert message={`記事を読み込めません: ${error}`} onRetry={refresh} />
      )}
      {data === null && error === null && <ArticleDetailSkeleton />}
      {data?.article && (
        <ArticleDetailView
          article={data.article}
          translation={translation}
          onChange={changeArticle}
        />
      )}
    </Box>
  )
}
