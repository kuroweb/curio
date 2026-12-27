import type { ReactNode } from 'react'

import {
  EmptyState,
  EmptyStateActions,
  EmptyStateDescription,
  EmptyStateTitle,
} from '@mantine/core'

interface Props {
  title: string
  headingLevel?: 1 | 2
  description?: string
  children?: ReactNode
}

export function Notice({ title, headingLevel = 2, description, children }: Props) {
  return (
    <EmptyState px='md' py={56}>
      <EmptyStateTitle order={headingLevel}>{title}</EmptyStateTitle>
      {description && <EmptyStateDescription>{description}</EmptyStateDescription>}
      {children && (
        <EmptyStateActions mt='xs' style={{ justifyContent: 'center' }}>
          {children}
        </EmptyStateActions>
      )}
    </EmptyState>
  )
}
