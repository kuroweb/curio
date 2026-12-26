interface Props {
  title: string
  read: boolean
  onToggle: () => void
}

export function ReadToggle({ title, read, onToggle }: Props) {
  const label = read ? '未読に戻す' : '既読にする'

  return (
    <button
      type='button'
      className={`absolute -right-2 bottom-0 z-1 h-11 w-22 cursor-pointer px-2 text-right text-sm underline underline-offset-4 hover:text-base-content ${read ? '' : 'text-base-content/75'}`}
      aria-label={`${label}: ${title}`}
      onClick={onToggle}
    >
      {label}
    </button>
  )
}
