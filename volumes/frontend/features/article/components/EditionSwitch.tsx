'use client'

import { SegmentedControl } from '@mantine/core'
import { useRouter } from 'next/navigation'

import { EDITION_PATH, TODAY_PATH } from '../lib/path'

import classes from './ArticleLayoutControl.module.css'

const OPTIONS = [
  { value: TODAY_PATH, label: '今日' },
  { value: EDITION_PATH, label: '一覧' },
]

interface Props {
  value: typeof TODAY_PATH | typeof EDITION_PATH
}

export function EditionSwitch({ value }: Props) {
  const router = useRouter()

  return (
    <SegmentedControl
      aria-label='今日の紙面と紙面一覧の切り替え'
      classNames={{ label: classes.label }}
      data={OPTIONS}
      value={value}
      onChange={(path) => router.push(path)}
    />
  )
}
