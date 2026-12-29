import { Stack } from '@mantine/core'

import { PageHeader } from '@/components/ui/PageHeader'
import { EditionFieldSettingPanel } from '@/features/article/components/EditionFieldSettingPanel'
import { EditionRecomposePanel } from '@/features/article/components/EditionRecomposePanel'

import type { Metadata } from 'next'

export const metadata: Metadata = { title: '紙面の設定' }

export default function Page() {
  return (
    <>
      <PageHeader title='紙面の設定' />
      <Stack gap='xl'>
        <EditionFieldSettingPanel />
        <EditionRecomposePanel />
      </Stack>
    </>
  )
}
