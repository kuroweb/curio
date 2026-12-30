import type { ReactNode } from 'react'

function Icon({ children }: { children: ReactNode }) {
  return (
    <svg
      viewBox='0 0 24 24'
      width='20'
      height='20'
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

export function EditionIcon() {
  return (
    <Icon>
      <path d='M4 5h12v14H6a2 2 0 0 1-2-2zM16 9h4v8a2 2 0 0 1-4 0M7 9h6M7 13h6M7 16h4' />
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

export function SavedIcon({ filled = false }: { filled?: boolean }) {
  return (
    <Icon>
      <path d='M6 4h12v16l-6-4-6 4z' fill={filled ? 'currentColor' : 'none'} />
    </Icon>
  )
}

export function SearchIcon() {
  return (
    <Icon>
      <path d='M4 10.5a6.5 6.5 0 1 0 13 0 6.5 6.5 0 0 0-13 0M15.5 15.5 20 20' />
    </Icon>
  )
}

export function PreviousIcon() {
  return (
    <Icon>
      <path d='M15 5l-7 7 7 7' />
    </Icon>
  )
}

export function NextIcon() {
  return (
    <Icon>
      <path d='M9 5l7 7-7 7' />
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

export function FieldIcon() {
  return (
    <Icon>
      <path d='M10 4 8 20M16 4l-2 16M5 9h15M4 15h15' />
    </Icon>
  )
}

export function SlidersIcon() {
  return (
    <Icon>
      <path d='M4 8h8M18 8h2M4 16h2M12 16h8M12 8a3 3 0 1 0 6 0 3 3 0 1 0-6 0M6 16a3 3 0 1 0 6 0 3 3 0 1 0-6 0' />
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

export function FlagIcon() {
  return (
    <Icon>
      <path d='M6 21V4h12l-3 4.5 3 4.5H6' />
    </Icon>
  )
}

export function MoreIcon() {
  return (
    <Icon>
      <path d='M5 12h.01M12 12h.01M19 12h.01' strokeWidth='2.5' />
    </Icon>
  )
}

export function LightIcon() {
  return (
    <Icon>
      <circle cx='12' cy='12' r='4' />
      <path d='M12 3v2M12 19v2M3 12h2M19 12h2M5.6 5.6 7 7M17 17l1.4 1.4M5.6 18.4 7 17M17 7l1.4-1.4' />
    </Icon>
  )
}

export function DarkIcon() {
  return (
    <Icon>
      <path d='M20 14.5A8.5 8.5 0 0 1 9.5 4a8.5 8.5 0 1 0 10.5 10.5z' />
    </Icon>
  )
}

export function DeviceIcon() {
  return (
    <Icon>
      <rect x='3' y='4' width='18' height='12' rx='2' />
      <path d='M8 20h8M12 16v4' />
    </Icon>
  )
}

export function CheckIcon() {
  return (
    <Icon>
      <path d='m5 12.5 4.5 4.5L19 7.5' />
    </Icon>
  )
}

export function PencilIcon() {
  return (
    <Icon>
      <path d='M4 20l1-4L16.5 4.5a2.1 2.1 0 0 1 3 3L8 19l-4 1zM14.5 6.5l3 3' />
    </Icon>
  )
}

export function GripIcon() {
  return (
    <Icon>
      <path d='M5 8h14M5 12h14M5 16h14' />
    </Icon>
  )
}

export function AddCircleIcon() {
  return (
    <Icon>
      <circle cx='12' cy='12' r='9' />
      <path d='M12 8v8M8 12h8' />
    </Icon>
  )
}

export function RemoveCircleIcon() {
  return (
    <Icon>
      <circle cx='12' cy='12' r='9' />
      <path d='M8 12h8' />
    </Icon>
  )
}
