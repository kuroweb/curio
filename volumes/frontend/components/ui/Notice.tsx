import type { ReactNode } from 'react'

interface Props {
  title: string
  headingLevel?: 'h1' | 'h2'
  description?: string
  children?: ReactNode
}

export function Notice({ title, headingLevel: Heading = 'h2', description, children }: Props) {
  return (
    <div className='flex flex-col items-center gap-3 px-4 py-14 text-center'>
      <Heading className='text-lg font-semibold'>{title}</Heading>
      {description && (
        <p className='max-w-md text-sm text-balance text-base-content/75'>{description}</p>
      )}
      {children && <div className='mt-2 flex flex-wrap justify-center gap-2'>{children}</div>}
    </div>
  )
}
