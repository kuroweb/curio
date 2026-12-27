import { Group, Skeleton, Stack, VisuallyHidden } from '@mantine/core'

const WIDTHS = ['80%', '60%', '92%', '66%', '75%']

export function ArticleListSkeleton() {
  return (
    <div role='status'>
      <VisuallyHidden>読み込み中</VisuallyHidden>
      <Stack gap='xl' pt='md' aria-hidden='true'>
        {WIDTHS.map((width) => (
          <Group key={width} align='start' wrap='nowrap' gap='xl'>
            <Stack gap='sm' flex={1}>
              <Skeleton height={16} width={width} />
              <Skeleton height={12} />
              <Skeleton height={12} width='70%' />
              <Skeleton height={12} width={128} />
            </Stack>
            <Skeleton height='auto' w={{ base: 112, sm: 176 }} style={{ aspectRatio: '16 / 9' }} />
          </Group>
        ))}
      </Stack>
    </div>
  )
}
