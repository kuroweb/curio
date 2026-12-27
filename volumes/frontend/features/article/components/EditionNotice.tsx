import type { EditionStatus } from '../api/types'

const REASONS: Record<Exclude<EditionStatus, 'published'>, string> = {
  waiting: '今日の紙面はまだ組んでいません。紙面は毎朝6時に組み始めます。',
  composing: '今日の紙面を組んでいる途中です。組み終わると、ここに出ます。',
  not_configured: 'Claude のトークンが設定されていないので、紙面を組めません。',
  failed: 'LLM の利用枠を使い切ったか、紙面作りに失敗したので、今日の紙面はありません。',
}

interface Props {
  status: Exclude<EditionStatus, 'published'>
}

export function EditionNotice({ status }: Props) {
  return (
    <p className='mb-6 rounded-box bg-base-200 px-4 py-3 text-sm'>
      <span className='font-semibold'>新着順で表示しています。</span>
      {REASONS[status]}
    </p>
  )
}
