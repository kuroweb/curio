'use client'

import { useState } from 'react'

import { Button, Group, Modal, Stack, Text } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { PendingButton } from '@/components/ui/PendingButton'
import { errorMessage } from '@/lib/format'

import { createExcludedSite } from '../api/excludedSites'

import type { ExcludedSiteDeletionPreview } from '../api/types'

interface Props {
  preview: ExcludedSiteDeletionPreview
  opened: boolean
  onExclude: () => void
  onClose: () => void
}

export function ExcludeSiteDialog({ preview, opened, onExclude, onClose }: Props) {
  const [saving, setSaving] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const { domain, deletedArticleCount, deletedSavedArticleCount } = preview

  const submit = async () => {
    setSaving(true)
    setError(null)
    try {
      await createExcludedSite(domain)
      onExclude()
    } catch (error) {
      setError(`除外できませんでした: ${errorMessage(error)}`)
      setSaving(false)
    }
  }

  return (
    <Modal
      opened={opened}
      onClose={() => {
        if (!saving) onClose()
      }}
      title={`${domain} の記事を除外しますか？`}
      closeButtonProps={{ 'aria-label': '閉じる' }}
      centered
      styles={{ title: { fontWeight: 600, overflowWrap: 'anywhere' } }}
    >
      <Stack>
        {deletedArticleCount === 0 ? (
          <Text size='sm'>消える記事はありません。</Text>
        ) : (
          <Stack gap='xs'>
            <Text size='sm'>
              すでにある記事 <strong>{deletedArticleCount}件</strong> が消えます。
            </Text>
            {deletedSavedArticleCount > 0 && (
              <Text size='sm'>
                このうち <strong>{deletedSavedArticleCount}件</strong>{' '}
                は「あとで読む」に入れた記事です。
              </Text>
            )}
            <Text size='sm' fw={600} c='var(--mantine-color-error)'>
              消えた記事は、除外を外しても戻りません。
            </Text>
          </Stack>
        )}
        {error !== null && <ErrorAlert message={error} />}
        <Group justify='flex-end' gap='sm'>
          <Button variant='default' data-autofocus disabled={saving} onClick={onClose}>
            キャンセル
          </Button>
          <PendingButton color='danger' pending={saving} onClick={() => void submit()}>
            {saving ? '除外しています' : '除外する'}
          </PendingButton>
        </Group>
      </Stack>
    </Modal>
  )
}
