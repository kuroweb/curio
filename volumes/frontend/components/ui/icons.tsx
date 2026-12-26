import type { ReactNode } from 'react'

function Icon({ children }: { children: ReactNode }) {
  return (
    <svg
      viewBox='0 0 24 24'
      className='size-5 shrink-0'
      fill='none'
      stroke='currentColor'
      strokeWidth='1.75'
      strokeLinecap='round'
      strokeLinejoin='round'
      aria-hidden='true'
    >
      {children}
    </svg>
  )
}

export function TodayIcon() {
  return (
    <Icon>
      <rect x='4' y='5' width='16' height='15' rx='2' />
      <path d='M4 10h16M8 3v4M16 3v4M9 15l2 2 4-4' />
    </Icon>
  )
}

export function ListIcon() {
  return (
    <Icon>
      <path d='M9 6h11M9 12h11M9 18h11M4.5 6h.01M4.5 12h.01M4.5 18h.01' />
    </Icon>
  )
}

export function SourceIcon() {
  return (
    <Icon>
      <path d='M5 5a14 14 0 0 1 14 14M5 11a8 8 0 0 1 8 8M6 18h.01' />
    </Icon>
  )
}

export function StatusIcon() {
  return (
    <Icon>
      <path d='M3 12h4l3-7 4 14 3-7h4' />
    </Icon>
  )
}

export function UnreadIcon() {
  return (
    <Icon>
      <circle cx='12' cy='12' r='8.5' />
    </Icon>
  )
}

export function ReadIcon() {
  return (
    <Icon>
      <circle cx='12' cy='12' r='8.5' />
      <path d='m8.5 12.3 2.4 2.4 4.6-5' />
    </Icon>
  )
}
