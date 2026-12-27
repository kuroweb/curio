import type { ReactNode } from 'react'

import { Group, Title } from '@mantine/core'

interface Props {
  title: string
  children?: ReactNode
}

export function PageHeader({ title, children }: Props) {
  return (
    <Group justify='space-between' gap='xs' mih={44} mb='lg' wrap='nowrap'>
      <Title fz='clamp(1.25rem, 6.2vw, 1.5rem)' textWrap='balance'>
        {title}
      </Title>
      {children}
    </Group>
  )
}
