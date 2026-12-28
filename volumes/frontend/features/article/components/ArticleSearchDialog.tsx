'use client'

import { Modal } from '@mantine/core'
import { useRouter } from 'next/navigation'

import { articleSearchPath } from '../lib/path'

import { ArticleSearch } from './ArticleSearch'

interface Props {
  opened: boolean
  onClose: () => void
}

export function ArticleSearchDialog({ opened, onClose }: Props) {
  const router = useRouter()

  return (
    <Modal
      opened={opened}
      onClose={onClose}
      title='すべての記事を検索'
      closeButtonProps={{ 'aria-label': '閉じる' }}
    >
      <ArticleSearch
        query=''
        onSearch={(query) => {
          if (query === '') return
          onClose()
          router.push(articleSearchPath(query))
        }}
      />
    </Modal>
  )
}
