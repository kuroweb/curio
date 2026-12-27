export function ReadIcon({ filled }: { filled: boolean }) {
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
      <circle cx='12' cy='12' r='8.5' fill={filled ? 'currentColor' : 'none'} />
      <path
        d='m8.5 12.2 2.4 2.4 4.6-5'
        stroke={filled ? 'var(--mantine-color-body)' : 'currentColor'}
      />
    </svg>
  )
}
