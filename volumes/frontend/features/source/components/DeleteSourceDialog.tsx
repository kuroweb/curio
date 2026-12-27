'use client'

import { useCallback, useEffect, useState } from 'react'

import { Button, Group, Modal, Skeleton, Stack, Text, VisuallyHidden } from '@mantine/core'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { PendingButton } from '@/components/ui/PendingButton'
import { errorMessage } from '@/lib/format'

import { deleteSource, fetchDeletionPreview } from '../api/sources'

import type { DeletionPreview, Source } from '../api/types'

interface Props {
  source: Source
  opened: boolean
  onDelete: () => void
  onClose: () => void
}

export function DeleteSourceDialog({ source, opened, onDelete, onClose }: Props) {
  const [deleting, setDeleting] = useState(false)

  return (
    <Modal
      opened={opened}
      onClose={() => {
        if (!deleting) onClose()
      }}
      title={`「${source.name}」を削除しますか？`}
      closeButtonProps={{ 'aria-label': '閉じる' }}
      centered
      styles={{ title: { fontWeight: 600, overflowWrap: 'anywhere' } }}
    >
      <DeletionConfirmation
        source={source}
        deleting={deleting}
        onDeletingChange={setDeleting}
        onDelete={onDelete}
        onClose={onClose}
      />
    </Modal>
  )
}

interface ConfirmationProps extends Omit<Props, 'opened'> {
  deleting: boolean
  onDeletingChange: (deleting: boolean) => void
}

function DeletionConfirmation({
  source,
  deleting,
  onDeletingChange,
  onDelete,
  onClose,
}: ConfirmationProps) {
  const [preview, setPreview] = useState<DeletionPreview | null>(null)
  const [error, setError] = useState<string | null>(null)

  const loadPreview = useCallback(
    async (signal: AbortSignal) => {
      try {
        const next = await fetchDeletionPreview(source.id, signal)
        if (!signal.aborted) setPreview(next)
      } catch (error) {
        if (!signal.aborted) setError(`消える記事を調べられません: ${errorMessage(error)}`)
      }
    },
    [source.id],
  )

  useEffect(() => {
    const controller = new AbortController()
    void loadPreview(controller.signal)
    return () => controller.abort()
  }, [loadPreview])

  const submit = async () => {
    onDeletingChange(true)
    setError(null)
    try {
      await deleteSource(source.id)
      onDelete()
    } catch (error) {
      setError(`削除できませんでした: ${errorMessage(error)}`)
      onDeletingChange(false)
    }
  }

  return (
    <Stack>
      <div aria-live='polite'>
        {preview === null && error === null && (
          <>
            <VisuallyHidden>消える記事を調べています</VisuallyHidden>
            <Stack gap='sm' aria-hidden='true'>
              <Skeleton height={14} />
              <Skeleton height={14} width='70%' />
            </Stack>
          </>
        )}
        {preview && (
          <Stack gap='xs'>
            <Text size='sm'>
              この情報源だけから集めた記事 <strong>{preview.deletedArticleCount}件</strong>{' '}
              も消えます。
            </Text>
            {preview.deletedSavedArticleCount > 0 && (
              <Text size='sm'>
                このうち <strong>{preview.deletedSavedArticleCount}件</strong>{' '}
                は「あとで読む」に入れた記事です。
              </Text>
            )}
            {preview.keptArticleCount > 0 && (
              <Text size='sm'>
                ほかの情報源にも載った記事 {preview.keptArticleCount}件は残ります。
              </Text>
            )}
            <Text size='sm' fw={600} c='var(--mantine-color-error)'>
              削除すると、元には戻せません。
            </Text>
            <Text size='sm' c='dimmed'>
              記事を残したいときは、削除せずに休止してください。
            </Text>
          </Stack>
        )}
      </div>
      {error !== null && <ErrorAlert message={error} />}
      <Group justify='flex-end' gap='sm'>
        <Button variant='default' data-autofocus disabled={deleting} onClick={onClose}>
          キャンセル
        </Button>
        <PendingButton
          color='danger'
          disabled={preview === null}
          pending={deleting}
          onClick={() => void submit()}
        >
          {deleting ? '削除しています' : '削除する'}
        </PendingButton>
      </Group>
    </Stack>
  )
}
