'use client'

import { useCallback, useEffect, useId, useRef, useState } from 'react'

import { ErrorAlert } from '@/components/ui/ErrorAlert'
import { errorMessage } from '@/lib/format'

import { deleteSource, fetchDeletionPreview } from '../api/sources'

import type { DeletionPreview, Source } from '../api/types'

interface Props {
  source: Source
  onDelete: () => void
  onClose: () => void
}

export function DeleteSourceDialog({ source, onDelete, onClose }: Props) {
  const dialogRef = useRef<HTMLDialogElement>(null)
  const titleId = useId()
  const [preview, setPreview] = useState<DeletionPreview | null>(null)
  const [deleting, setDeleting] = useState(false)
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
    dialogRef.current?.showModal()
    void loadPreview(controller.signal)
    return () => controller.abort()
  }, [loadPreview])

  const submit = async () => {
    setDeleting(true)
    setError(null)
    try {
      await deleteSource(source.id)
      onDelete()
    } catch (error) {
      setError(`削除できませんでした: ${errorMessage(error)}`)
      setDeleting(false)
    }
  }

  return (
    <dialog
      ref={dialogRef}
      className='modal'
      aria-labelledby={titleId}
      onCancel={(event) => {
        if (deleting) event.preventDefault()
      }}
      onClose={onClose}
    >
      <div className='modal-box space-y-4 border border-base-300'>
        <h3 id={titleId} className='text-lg font-semibold wrap-anywhere'>
          「{source.name}」を削除しますか？
        </h3>
        <div className='space-y-2 text-sm' aria-live='polite'>
          {preview === null && error === null && <p>消える記事を調べています</p>}
          {preview && (
            <>
              <p>
                この情報源だけから集めた記事 <strong>{preview.deletedArticleCount}件</strong>{' '}
                も消えます。元には戻せません。
              </p>
              {preview.keptArticleCount > 0 && (
                <p>ほかの情報源にも載った記事 {preview.keptArticleCount}件は残ります。</p>
              )}
              <p>記事を残したいときは、削除せずに休止してください。</p>
            </>
          )}
        </div>
        {error !== null && <ErrorAlert message={error} />}
        <div className='modal-action'>
          <button
            type='button'
            className='btn'
            disabled={deleting}
            onClick={() => dialogRef.current?.close()}
          >
            キャンセル
          </button>
          <button
            type='button'
            className='btn btn-error'
            disabled={preview === null || deleting}
            onClick={() => void submit()}
          >
            {deleting ? '削除しています' : '削除する'}
          </button>
        </div>
      </div>
    </dialog>
  )
}
