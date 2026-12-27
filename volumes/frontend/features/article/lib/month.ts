interface Month<T> {
  // 「2026-12」の形
  month: string
  editions: T[]
}

export function groupByMonth<T extends { issuedOn: string }>(editions: T[]): Month<T>[] {
  const months: Month<T>[] = []
  for (const edition of editions) {
    const month = edition.issuedOn.slice(0, 7)
    const last = months.at(-1)
    if (last?.month === month) last.editions.push(edition)
    else months.push({ month, editions: [edition] })
  }
  return months
}

export function formatMonth(month: string): string {
  return new Date(`${month}-01`).toLocaleDateString('ja-JP', {
    timeZone: 'UTC',
    year: 'numeric',
    month: 'long',
  })
}
