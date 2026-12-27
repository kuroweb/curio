import { ErrorAlert } from './ErrorAlert'

interface Props {
  hasMore: boolean
  loading: boolean
  error: string | null
  onLoad: () => void
}

export function LoadMore({ hasMore, loading, error, onLoad }: Props) {
  return (
    <div className='mt-6 flex flex-col items-center gap-4'>
      {error !== null && <ErrorAlert message={`続きを読み込めません: ${error}`} />}
      {hasMore ? (
        <button type='button' className='btn' aria-disabled={loading} onClick={onLoad}>
          {loading ? '読み込み中' : '続きを読み込む'}
        </button>
      ) : (
        <p className='text-sm text-base-content/75'>すべて表示しました</p>
      )}
    </div>
  )
}
