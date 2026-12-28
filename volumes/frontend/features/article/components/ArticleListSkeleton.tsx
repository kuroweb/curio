import { Group, Skeleton, Stack, VisuallyHidden } from '@mantine/core'

import classes from './ArticleItem.module.css'
import pagesClasses from './ArticlePages.module.css'

import type { ArticleLayout } from '../hooks/useArticleLayout'

const WIDTHS = ['80%', '60%', '92%', '66%', '75%']

interface Props {
  layout?: ArticleLayout
  byDay?: boolean
}

export function ArticleListSkeleton({ layout = 'detail', byDay = false }: Props) {
  const detail = layout === 'detail'

  return (
    <div role='status'>
      <VisuallyHidden>読み込み中</VisuallyHidden>
      <div aria-hidden='true'>
        {byDay && (
          <Group h={22} className={pagesClasses.dayTitle}>
            <Skeleton height={16} width={144} />
          </Group>
        )}
        <ul className={pagesClasses.list}>
          {WIDTHS.map((width) => (
            <li key={width} className={classes.item}>
              <div className={`${classes.body} ${detail ? '' : classes.titleOnly}`}>
                <div className={classes.heading}>
                  {detail && <Skeleton height={16} width={96} my={2} />}
                  {detail && <Skeleton height={16} my={4} />}
                  <Skeleton height={16} width={width} my={4} />
                </div>
                {detail && (
                  <>
                    <div className={classes.eyecatch}>
                      <Skeleton height='auto' style={{ aspectRatio: '16 / 9' }} />
                    </div>
                    <Stack gap={10} className={classes.text}>
                      <Skeleton height={14} />
                      <Skeleton height={14} />
                      <Skeleton height={14} width={width} />
                    </Stack>
                  </>
                )}
                <div className={classes.footer}>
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
