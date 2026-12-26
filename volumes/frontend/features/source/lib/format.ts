export function formatDateTime(value: string): string {
  return new Date(value).toLocaleString('ja-JP')
}

export function formatInterval(minutes: number | null): string {
  if (minutes === null) return '自動'
  return minutes % 60 === 0 ? `${minutes / 60}時間` : `${minutes}分`
}

export function errorMessage(error: unknown): string {
  return error instanceof Error ? error.message : '通信に失敗しました'
}
