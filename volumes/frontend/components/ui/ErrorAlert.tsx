interface Props {
  message: string
  onRetry?: () => void
}

export function ErrorAlert({ message, onRetry }: Props) {
  return (
    <div
      role='alert'
      className='flex flex-wrap items-center justify-between gap-3 rounded-box border border-error px-4 py-3 text-sm text-error'
    >
      <p className='min-w-0 wrap-anywhere'>{message}</p>
      {onRetry && (
        <button type='button' className='btn btn-sm' onClick={onRetry}>
          もう一度読み込む
        </button>
      )}
    </div>
  )
}
