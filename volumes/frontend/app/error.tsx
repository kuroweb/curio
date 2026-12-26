'use client'

import { Notice } from '@/components/ui/Notice'

export default function ErrorPage({ retry }: { retry: () => void }) {
  return (
    <div role='alert'>
      <Notice
        headingLevel='h1'
        title='画面を表示できませんでした'
        description='予期しないエラーが起きました。もう一度試しても直らないときは、ページを読み込み直してください。'
      >
        <button type='button' className='btn btn-primary' onClick={() => retry()}>
          もう一度試す
        </button>
      </Notice>
    </div>
  )
}
