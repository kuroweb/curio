export const MAX_NAME_LENGTH = 20
export const MAX_NAMES = 10

const SEPARATOR = /[、､,，]/

// 保存するときの API のまとめ方と揃える。
function normalize(name: string): string {
  return name.normalize('NFKC').toLowerCase().replace(/\s/g, '')
}

export function isSameField(a: string, b: string): boolean {
  return normalize(a) === normalize(b)
}

export function splitNames(text: string): string[] {
  return text
    .split(SEPARATOR)
    .map((name) => name.trim().replace(/\s+/g, ' '))
    .filter((name) => name !== '')
}

export function mergeNames(names: string[], added: string[]): string[] {
  return added.reduce(
    (merged, name) =>
      merged.some((other) => isSameField(other, name)) ? merged : [...merged, name],
    names,
  )
}

export function addedNamesError(names: string[], added: string[]): string | null {
  if (added.length === 0) return '分野の名前を入力してください'
  if (added.some((name) => [...name].length > MAX_NAME_LENGTH)) {
    return `分野の名前は、1つ${MAX_NAME_LENGTH}文字以内で入力してください`
  }
  const merged = mergeNames(names, added)
  return merged.length > names.length && merged.length > MAX_NAMES
    ? `指定できるのは${MAX_NAMES}個までです`
    : null
}
