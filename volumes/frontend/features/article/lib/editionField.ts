export const MAX_NAMES = 10

// 保存するときの API のまとめ方と揃える。
function normalize(name: string): string {
  return name.normalize('NFKC').toLowerCase().replace(/\s/g, '')
}

export function isSameField(a: string, b: string): boolean {
  return normalize(a) === normalize(b)
}
