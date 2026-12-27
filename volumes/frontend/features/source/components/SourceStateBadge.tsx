import type { ReactNode } from 'react'

import { Badge, Loader } from '@mantine/core'

import { AlertIcon, PauseIcon } from './SourceIcons'

import type { Source } from '../api/types'

interface State {
  label: string
  color: 'green' | 'red' | 'yellow' | 'gray'
  variant?: 'default'
  icon?: ReactNode
}

function sourceState(source: Source): State {
  if (!source.enabled) return { label: '休止中', color: 'gray', icon: <PauseIcon /> }
  if (source.fetching) {
    return {
      label: '取得中',
      color: 'gray',
      icon: <Loader size={12} color='currentColor' aria-hidden='true' />,
    }
  }
  if (source.lastError !== null) return { label: '失敗', color: 'red', icon: <AlertIcon /> }
  if (source.lastSucceededAt === null) {
    return { label: '未取得', color: 'gray', variant: 'default' }
  }
  if (source.allItemsNew) return { label: '要確認', color: 'yellow', icon: <AlertIcon /> }
  return { label: '正常', color: 'green' }
}

export function SourceStateBadge({ source }: { source: Source }) {
  const { label, color, variant = 'light', icon } = sourceState(source)

  return (
    <Badge size='lg' variant={variant} color={color} leftSection={icon} flex='none'>
      {label}
    </Badge>
  )
}
