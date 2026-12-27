import { Skeleton, Stack, VisuallyHidden } from '@mantine/core'

const WIDTHS = ['80%', '60%', '92%', '66%', '75%']

export function ListSkeleton() {
  return (
    <div role='status'>
      <VisuallyHidden>読み込み中</VisuallyHidden>
      <Stack gap='xl' aria-hidden='true'>
        {WIDTHS.map((width) => (
          <Stack key={width} gap='sm'>
            <Skeleton height={16} width={width} />
            <Skeleton height={12} width={128} />
          </Stack>
        ))}
      </Stack>
    </div>
  )
}
