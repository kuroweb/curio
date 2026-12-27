import { Anchor, Group, Progress, Text } from '@mantine/core'
import Link from 'next/link'

import type { Article } from '../api/types'

interface Props {
  articles: Article[]
}

export function ReadingProgress({ articles }: Props) {
  const total = articles.length
  const readCount = articles.filter((article) => article.read).length
  const remaining = total - readCount

  return (
    <div>
      <Group justify='space-between' gap='md' mb={6}>
        <Text role='status' size='sm' fw={600}>
          {remaining === 0 ? 'すべて読み終わりました' : `残り ${remaining}件`}
        </Text>
        <Text size='sm' c='dimmed'>
          {total}件中 {readCount}件が既読
        </Text>
      </Group>
      <Progress value={(readCount / total) * 100} size='sm' mb='lg' aria-label='紙面を読んだ割合' />
      {remaining === 0 && (
        <Text size='sm' c='dimmed' mb='lg'>
          続けて読むなら、
          <Anchor component={Link} href='/article?unread=true' inherit underline='always'>
            ほかの未読の記事
          </Anchor>
          へ。
        </Text>
      )}
    </div>
  )
}
