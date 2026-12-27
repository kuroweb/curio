import { Group, SimpleGrid, Skeleton, Stack, VisuallyHidden } from '@mantine/core'

import classes from './TopicItem.module.css'

const MAINS = ['80%', '60%', '92%', '66%']

export function EditionSkeleton() {
  return (
    <div role='status'>
      <VisuallyHidden>読み込み中</VisuallyHidden>
      <Stack gap={40} aria-hidden='true'>
        <Skeleton height={8} />
        <div className={`${classes.body} ${classes.front}`}>
          <div className={classes.eyecatch}>
            <Skeleton height='auto' style={{ aspectRatio: '16 / 9' }} />
          </div>
          <Stack gap='sm' className={classes.headline}>
            <Skeleton height={32} />
            <Skeleton height={32} width='70%' />
          </Stack>
          <div className={classes.text}>
            <Skeleton height={14} />
            <Skeleton height={14} width='85%' />
          </div>
        </div>
        <SimpleGrid cols={{ base: 1, sm: 2 }} spacing={40}>
          {MAINS.map((width) => (
            <Group key={width} align='start' wrap='nowrap'>
              <Stack gap='sm' flex={1}>
                <Skeleton height={18} width={width} />
                <Skeleton height={12} />
                <Skeleton height={12} width='70%' />
              </Stack>
              <Skeleton height={72} width={128} />
            </Group>
          ))}
        </SimpleGrid>
      </Stack>
    </div>
  )
}
