import type { ReactNode } from 'react'

function Icon({ children }: { children: ReactNode }) {
  return (
    <svg
      viewBox='0 0 24 24'
      width='14'
      height='14'
      fill='none'
      stroke='currentColor'
      strokeWidth='2.5'
      strokeLinecap='round'
      strokeLinejoin='round'
      aria-hidden='true'
    >
      {children}
    </svg>
  )
}

export function AlertIcon() {
  return (
    <Icon>
      <path d='M12 3 2 20.5h20zM12 10v4.5M12 17.5h.01' />
    </Icon>
  )
}

export function PauseIcon() {
  return (
    <Icon>
      <path d='M8 5v14M16 5v14' />
    </Icon>
  )
}
