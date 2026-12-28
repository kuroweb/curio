const graphemes = new Intl.Segmenter('ja', { granularity: 'grapheme' })

interface Part {
  start: number
  text: string
  matched: boolean
}

function normalize(text: string): string {
  return text.normalize('NFKC').toLowerCase()
}

// 正規化すると文字数が変わるので、正規化した文字ごとに、元の文字の番号を持つ。
function normalizeWithIndexes(characters: string[]) {
  const normalized = characters.map(normalize)
  return {
    text: normalized.join(''),
    indexes: normalized.flatMap((character, index) => Array<number>(character.length).fill(index)),
  }
}

// 合ったとみなす決まりは、API の検索と揃える。英数字の言葉は、単語の先頭からだけ合わせる。
function findPositions(text: string, word: string): number[] {
  const positions: number[] = []
  for (let at = text.indexOf(word); at !== -1; at = text.indexOf(word, at + 1)) {
    const insideWord = /^[a-z0-9]{2}/.test(text.slice(Math.max(at - 1, 0), at + 1))
    if (!insideWord) positions.push(at)
  }
  return positions
}

export function splitByMatch(text: string, query: string): Part[] {
  const words = normalize(query).split(/\s+/).filter(Boolean)
  if (words.length === 0) return [{ start: 0, text, matched: false }]

  const characters = Array.from(graphemes.segment(text), ({ segment }) => segment)
  const normalized = normalizeWithIndexes(characters)
  const matched = new Set(
    words.flatMap((word) =>
      findPositions(normalized.text, word).flatMap((at) =>
        normalized.indexes.slice(at, at + word.length),
      ),
    ),
  )

  const parts: Part[] = []
  characters.forEach((character, index) => {
    const last = parts.at(-1)
    if (last?.matched === matched.has(index)) last.text += character
    else parts.push({ start: index, text: character, matched: matched.has(index) })
  })
  return parts
}
