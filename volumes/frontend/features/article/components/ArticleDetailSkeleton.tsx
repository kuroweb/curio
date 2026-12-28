import { Skeleton, Stack, VisuallyHidden } from '@mantine/core'

const SECTIONS = ['32%', '40%', '28%']

export function ArticleDetailSkeleton() {
  return (
    <div role='status'>
      <VisuallyHidden>読み込み中</VisuallyHidden>
      <Stack gap='xl' aria-hidden='true'>
        <Skeleton height={32} />
        {SECTIONS.map((width) => (
          <Stack key={width} gap='sm'>
            <Skeleton height={18} width={width} />
            <Skeleton height={14} />
            <Skeleton height={14} />
            <Skeleton height={14} width='70%' />
          </Stack>
        ))}
      </Stack>
    </div>
  )
}
