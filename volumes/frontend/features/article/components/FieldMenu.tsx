'use client'

import { useState } from 'react'

import { ActionIcon, Loader, Menu } from '@mantine/core'

import { MoreIcon } from '@/components/ui/icons'

import classes from './FieldMenu.module.css'

import type { ManagedField } from '../api/types'

interface Props {
  field: ManagedField
  pending: boolean
  mergeable: boolean
  onRename: () => void
  onMerge: () => void
  onExclude: () => void
}

export function FieldMenu({ field, pending, mergeable, onRename, onMerge, onExclude }: Props) {
  const [opened, setOpened] = useState(false)

  return (
    <Menu
      position='bottom-end'
      width={220}
      opened={opened}
      onChange={(opened) => setOpened(opened && !pending)}
    >
      <Menu.Target>
        {/* loading は disabled になり、メニューを閉じたあとのキーボードの位置が失われる。 */}
        <ActionIcon
          variant='subtle'
          color='gray'
          className={classes.more}
          aria-disabled={pending || undefined}
          aria-label={`${field.name}の操作`}
        >
          {pending ? <Loader size='xs' color='currentColor' aria-hidden='true' /> : <MoreIcon />}
        </ActionIcon>
      </Menu.Target>
      <Menu.Dropdown>
        <Menu.Item className={classes.item} onClick={onRename}>
          名前を変える
        </Menu.Item>
        <Menu.Item className={classes.item} disabled={!mergeable} onClick={onMerge}>
          ほかの分野にまとめる
        </Menu.Item>
        <Menu.Item className={classes.item} onClick={onExclude}>
          外す
        </Menu.Item>
      </Menu.Dropdown>
    </Menu>
  )
}
