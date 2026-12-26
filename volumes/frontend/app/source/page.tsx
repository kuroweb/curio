import Link from 'next/link'

import { SourceList } from '@/features/source/components/SourceList'

export default function Page() {
  return (
    <main>
      <h1>情報源</h1>
      <p>
        <Link href='/source/new'>情報源を登録する</Link>
      </p>
      <SourceList />
    </main>
  )
}
