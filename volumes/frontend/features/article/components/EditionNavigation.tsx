'use client'

import type { ReactNode } from 'react'

import { ActionIcon, ActionIconGroup, Group, Tooltip } from '@mantine/core'
import Link from 'next/link'

import { NextIcon, PreviousIcon } from '@/components/ui/icons'
import { formatDay } from '@/lib/format'

import { EDITION_PATH } from '../lib/path'

import type { Edition } from '../api/types'

interface DayButtonProps {
  day: '前の日' | '次の日'
  issuedOn: string | null
  rel: 'prev' | 'next'
  children: ReactNode
}

function DayButton({ day, issuedOn, rel, children }: DayButtonProps) {
  if (issuedOn === null) {
    return (
      <ActionIcon disabled variant='default' size={44} aria-label={`${day}の紙面はありません`}>
        {children}
      </ActionIcon>
    )
  }

  return (
    <Tooltip label={formatDay(issuedOn)} events={{ hover: true, focus: true, touch: false }}>
      <ActionIcon
        component={Link}
        href={`${EDITION_PATH}/${issuedOn}`}
        rel={rel}
        variant='default'
        size={44}
        aria-label={`${day}（${formatDay(issuedOn)}）の紙面へ`}
      >
        {children}
      </ActionIcon>
    </Tooltip>
  )
}

interface Props {
  edition: Edition
  label: string
}

export function EditionNavigation({ edition, label }: Props) {
  const { previousIssuedOn, nextIssuedOn } = edition
  if (previousIssuedOn === null && nextIssuedOn === null) return null

  return (
    // 題名が2行になっても、ボタンの高さを動かさない。
    <Group
      component='nav'
      aria-label={label}
      justify='flex-end'
      flex='none'
      style={{ alignSelf: 'flex-start' }}
    >
      <ActionIconGroup>
        <DayButton day='前の日' issuedOn={previousIssuedOn} rel='prev'>
          <PreviousIcon />
        </DayButton>
        <DayButton day='次の日' issuedOn={nextIssuedOn} rel='next'>
          <NextIcon />
        </DayButton>
      </ActionIconGroup>
    </Group>
  )
}
