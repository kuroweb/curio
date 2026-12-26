import type { ReactNode } from 'react'

interface Props {
  title: string
  children?: ReactNode
}

export function PageHeader({ title, children }: Props) {
  return (
    <div className='mb-6 flex min-h-10 flex-wrap items-center justify-between gap-x-4 gap-y-2'>
      <h1 className='text-2xl font-bold'>{title}</h1>
      {children}
    </div>
  )
}
