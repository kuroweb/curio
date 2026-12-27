import type { ReactNode } from 'react'

import { Group, Title } from '@mantine/core'

interface Props {
  title: string
  children?: ReactNode
}

export function PageHeader({ title, children }: Props) {
  return (
    <Group justify='space-between' gap='sm' mih={40} mb='lg'>
      <Title>{title}</Title>
      {children}
    </Group>
  )
}
