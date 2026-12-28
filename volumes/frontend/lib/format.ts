export function formatDateTime(value: string): string {
  return new Date(value).toLocaleString('ja-JP', {
    timeZone: 'Asia/Tokyo',
    dateStyle: 'medium',
    timeStyle: 'short',
  })
}

export function formatDate(value: string): string {
  const date = new Date(value)
  const sameYear = dayInJapan(date).slice(0, 4) === todayInJapan().slice(0, 4)
  return date.toLocaleDateString('ja-JP', {
    timeZone: 'Asia/Tokyo',
    ...(!sameYear && { year: 'numeric' }),
    month: 'long',
    day: 'numeric',
  })
}

export function formatTime(value: string): string {
  return new Date(value).toLocaleTimeString('ja-JP', {
    timeZone: 'Asia/Tokyo',
    hour: 'numeric',
    minute: '2-digit',
  })
}

export function formatCount(value: number): string {
  return value.toLocaleString('ja-JP')
}

export function dayInJapan(date: Date): string {
  return date.toLocaleDateString('en-CA', { timeZone: 'Asia/Tokyo' })
}

export function isDate(date: string): boolean {
  return /^\d{4}-\d{2}-\d{2}$/.test(date) && !Number.isNaN(Date.parse(date))
}

export function todayInJapan(): string {
  return dayInJapan(new Date())
}

export function formatDay(date: string): string {
  // サーバーとブラウザのタイムゾーンが違っても、同じ表示にする。
  const sameYear = date.slice(0, 4) === todayInJapan().slice(0, 4)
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
