export function formatDateTime(value: string): string {
  return new Date(value).toLocaleString('ja-JP', { dateStyle: 'medium', timeStyle: 'short' })
}

export function formatDate(value: string): string {
  const date = new Date(value)
  const sameYear = date.getFullYear() === new Date().getFullYear()
  return date.toLocaleDateString('ja-JP', {
    ...(!sameYear && { year: 'numeric' }),
    month: 'long',
    day: 'numeric',
  })
}

export function formatDay(date: string): string {
  const sameYear = date.startsWith(`${new Date().getFullYear()}-`)
  return new Date(date).toLocaleDateString('ja-JP', {
    timeZone: 'UTC',
    ...(!sameYear && { year: 'numeric' }),
    month: 'long',
    day: 'numeric',
    weekday: 'short',
  })
}

export function errorMessage(error: unknown): string {
  return error instanceof Error ? error.message : '通信に失敗しました'
}
