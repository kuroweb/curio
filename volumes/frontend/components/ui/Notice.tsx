import type { ReactNode } from 'react'

import {
  EmptyState,
  EmptyStateActions,
  EmptyStateDescription,
  EmptyStateIndicator,
  EmptyStateTitle,
} from '@mantine/core'

interface Props {
  title: string
  headingLevel?: 1 | 2
  description?: string
  icon?: ReactNode
  children?: ReactNode
}

export function Notice({ title, headingLevel = 2, description, icon, children }: Props) {
  return (
    <EmptyState px='md' py={56}>
      {icon && <EmptyStateIndicator>{icon}</EmptyStateIndicator>}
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
