import type { ReactNode } from 'react'

import { Group, Title } from '@mantine/core'

interface Props {
  title: string
  children?: ReactNode
}

export function PageHeader({ title, children }: Props) {
  return (
    <Group justify='space-between' gap='xs' mih={44} mb='lg' wrap='nowrap'>
      <Title fz={{ base: '1.25rem', xs: 'h1' }} textWrap='balance'>
        {title}
      </Title>
      {children}
    </Group>
  )
}
