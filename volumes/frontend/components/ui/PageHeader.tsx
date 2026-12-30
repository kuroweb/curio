import type { ReactNode } from 'react'

import { Box, Group, Title, VisuallyHidden } from '@mantine/core'

interface Props {
  title: string
  // 画面の下にナビゲーションを出す幅で、題名の代わりに見せるもの。
  narrowTitle?: ReactNode
  children?: ReactNode
}

export function PageHeader({ title, narrowTitle, children }: Props) {
  return (
    <Group justify='space-between' gap='xs' mih={44} mb='lg' wrap='nowrap'>
      {narrowTitle && (
        <Box hiddenFrom='md'>
          <VisuallyHidden>
            <Title>{title}</Title>
          </VisuallyHidden>
          {narrowTitle}
        </Box>
      )}
      <Title
        visibleFrom={narrowTitle ? 'md' : undefined}
        fz={{ base: '1.25rem', xs: 'h1' }}
        textWrap='balance'
      >
        {title}
      </Title>
      {children}
    </Group>
  )
}
