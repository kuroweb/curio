const ROWS = ['w-4/5', 'w-3/5', 'w-11/12', 'w-2/3', 'w-3/4']

export function ListSkeleton() {
  return (
    <div role='status'>
      <span className='sr-only'>読み込み中</span>
      <div className='divide-y divide-base-300 border-y border-base-300' aria-hidden='true'>
        {ROWS.map((width) => (
          <div key={width} className='space-y-3 py-4'>
            <div className={`skeleton h-4 ${width}`} />
            <div className='skeleton h-3 w-32' />
          </div>
        ))}
      </div>
    </div>
  )
}
