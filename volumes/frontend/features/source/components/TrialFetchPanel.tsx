import { useTrialFetch } from '../hooks/useTrialFetch'

export function TrialFetchPanel({ url }: { url: string }) {
  const { state, start } = useTrialFetch()

  return (
    <div>
      <button
        type='button'
        disabled={url.trim() === '' || state.phase === 'running'}
        onClick={() => void start(url)}
      >
        試しに取得する
      </button>
      <div aria-live='polite'>
        {state.phase === 'running' && <p>取得しています</p>}
        {state.phase === 'done' && (
          <>
            <p>{state.result.itemCount}件の記事を読み取れました</p>
            <ul>
              {state.result.titles.map((title, index) => (
                // eslint-disable-next-line @eslint-react/no-array-index-key -- 題名は重複することがあり、並びは変わらない
                <li key={index}>{title}</li>
              ))}
            </ul>
            {state.result.itemCount !== null &&
              state.result.itemCount > state.result.titles.length && (
                <p>ほか{state.result.itemCount - state.result.titles.length}件</p>
              )}
          </>
        )}
      </div>
      {state.phase === 'failed' && <p role='alert'>取得できませんでした: {state.message}</p>}
    </div>
  )
}
