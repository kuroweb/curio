import { Skeleton, Stack, VisuallyHidden } from '@mantine/core'

import viewClasses from './EditionView.module.css'
import classes from './TopicItem.module.css'

const HEADLINES = ['80%', '60%', '92%', '66%']

// 一面のない日もあるので、どの日にもある「主な話題」の形で待つ。
export function EditionSkeleton() {
  return (
    <div role='status'>
      <VisuallyHidden>読み込み中</VisuallyHidden>
      <div className={viewClasses.section} aria-hidden='true'>
        <div className={viewClasses.title}>
          <Skeleton height={14} width={56} my={4} />
        </div>
        <ul className={viewClasses.grid}>
          {HEADLINES.map((width) => (
            <li key={width}>
              <div className={`${classes.body} ${classes.main}`}>
                <div className={classes.heading}>
                  <Skeleton height={16} width={96} my={2} />
                  <Skeleton height={18} my={4} />
                  <Skeleton height={18} width={width} my={4} />
                </div>
                <div className={classes.eyecatch}>
                  <Skeleton height={72} />
                </div>
                <div className={classes.text}>
                  <Stack gap={10} my={5}>
                    <Skeleton height={14} />
                    <Skeleton height={14} />
                    <Skeleton height={14} width={width} />
                  </Stack>
                  <Skeleton height={14} width='88%' my={5} />
                  <Skeleton height={14} width={160} my={15} />
                </div>
              </div>
            </li>
          ))}
        </ul>
      </div>
    </div>
  )
}
