import { Skeleton, Stack, VisuallyHidden } from '@mantine/core'

import classes from './ArticleDetailView.module.css'

const PARAGRAPHS = ['70%', '45%', '85%']

export function ArticleDetailSkeleton() {
  return (
    <div role='status'>
      <VisuallyHidden>読み込み中</VisuallyHidden>
      <div aria-hidden='true'>
        <div className={classes.header}>
          <Skeleton height={16} width={128} my={2} />
          <Skeleton height={26} my={4} />
          <Skeleton height={26} width='55%' my={4} />
          <Skeleton height={14} width={200} my={15} />
        </div>
        <Stack gap={14} className={classes.summary}>
          <Skeleton height={14} />
          <Skeleton height={14} />
          <Skeleton height={14} width='60%' />
        </Stack>
        <Skeleton height={36} width={108} mb='md' />
        <Stack gap='xl'>
          {PARAGRAPHS.map((width) => (
            <Stack key={width} gap={14}>
              <Skeleton height={14} />
              <Skeleton height={14} />
              <Skeleton height={14} width={width} />
            </Stack>
          ))}
        </Stack>
      </div>
    </div>
  )
}
