import { ErrorAlert } from '@/components/ui/ErrorAlert'

import { useTrialFetch } from '../hooks/useTrialFetch'

export function TrialFetchPanel({ url }: { url: string }) {
  const { state, start } = useTrialFetch()

  return (
    <div className='mt-3 space-y-3'>
      <button
        type='button'
        className='btn btn-sm'
        disabled={url.trim() === '' || state.phase === 'running'}
        onClick={() => void start(url)}
      >
        試しに取得する
      </button>
      <div aria-live='polite' className='text-sm'>
        {state.phase === 'running' && (
          <p className='flex items-center gap-2'>
            <span className='loading loading-xs loading-spinner' aria-hidden='true' />
            取得しています
          </p>
        )}
        {state.phase === 'done' && (
          <>
            <p className='font-semibold'>{state.result.itemCount}件の記事を読み取れました</p>
            <ul className='mt-2 max-h-72 list-disc space-y-1 overflow-y-auto border-l-2 border-base-300 pl-8 wrap-anywhere'>
              {state.result.titles.map((title, index) => (
                // eslint-disable-next-line @eslint-react/no-array-index-key -- 題名は重複することがあり、並びは変わらない
                <li key={index}>{title}</li>
              ))}
            </ul>
            {state.result.itemCount !== null &&
              state.result.itemCount > state.result.titles.length && (
                <p className='mt-2'>ほか{state.result.itemCount - state.result.titles.length}件</p>
              )}
          </>
        )}
      </div>
      {state.phase === 'failed' && (
        <ErrorAlert message={`取得できませんでした: ${state.message}`} />
      )}
    </div>
  )
}
