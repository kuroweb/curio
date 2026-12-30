import { Box } from '@mantine/core'

import { PageHeader } from '@/components/ui/PageHeader'
import { EditionArchive } from '@/features/article/components/EditionArchive'
import { EditionSwitch } from '@/features/article/components/EditionSwitch'
import { ARTICLE_LIST_WIDTH } from '@/features/article/lib/listWidth'
import { EDITION_PATH } from '@/features/article/lib/path'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: '紙面一覧' }

export default function Page() {
  return (
    <Box maw={ARTICLE_LIST_WIDTH}>
      <PageHeader title='紙面一覧' narrowTitle={<EditionSwitch value={EDITION_PATH} />} />
      <EditionArchive />
    </Box>
  )
}
