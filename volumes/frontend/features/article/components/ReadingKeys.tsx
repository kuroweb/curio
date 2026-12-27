'use client'

import { Kbd, Modal, Table } from '@mantine/core'
import { useDisclosure } from '@mantine/hooks'

import { useReadingKeys } from '../hooks/useReadingKeys'

const KEYS = [
  ['j', '次へ移る'],
  ['k', '前へ移る'],
  ['Enter', '選んでいるものを開く'],
  ['m', '既読にする、未読に戻す'],
  ['s', '「あとで読む」に入れる、外す'],
  ['/', '「すべての記事」で検索の欄へ移る'],
  ['?', 'この一覧を開く'],
]

export function ReadingKeys() {
  const [opened, { open, close }] = useDisclosure(false)
  useReadingKeys(open)

  return (
    <Modal
      opened={opened}
      onClose={close}
      title='キーボードの操作'
      closeButtonProps={{ 'aria-label': '閉じる' }}
    >
      <Table>
        <Table.Tbody>
          {KEYS.map(([key, label]) => (
            <Table.Tr key={key}>
              <Table.Th scope='row' w={80}>
                <Kbd>{key}</Kbd>
              </Table.Th>
              <Table.Td>{label}</Table.Td>
            </Table.Tr>
          ))}
        </Table.Tbody>
      </Table>
    </Modal>
  )
}
