export function formatInterval(minutes: number | null): string {
  if (minutes === null) return '自動'
  return minutes % 60 === 0 ? `${minutes / 60}時間` : `${minutes}分`
}
