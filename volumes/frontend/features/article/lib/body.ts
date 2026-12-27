export interface ListItem {
  depth: number
  number: number | null
  text: string
}

export type BodyBlock =
  | { type: 'heading'; level: number; text: string }
  | { type: 'paragraph'; text: string }
  | { type: 'list'; items: ListItem[] }
  | { type: 'code'; text: string }
  | { type: 'table'; head: string[] | null; rows: string[][] }

const FENCE = /^`{3,}$/
const HEADING = /^(#{1,6}) (.+)$/
const ITEM = /^((?: {2})*)(?:-|(\d{1,4})\.) (.+)$/
const ROW = /^\|(.*)\|$/
// 印と同じ文字で始まる段落には、印ではないことを示す \ が付いている。
const ESCAPE = /^\\(?=[-#\d|`\\])/

function takeWhile(lines: string[], start: number, pattern: RegExp): string[] {
  const end = lines.findIndex((line, index) => index >= start && !pattern.test(line))
  return lines.slice(start, end === -1 ? undefined : end)
}

function parseItem(line: string): ListItem {
  const [, indent = '', number, text = ''] = ITEM.exec(line) ?? []
  return { depth: indent.length / 2, number: number === undefined ? null : Number(number), text }
}

function parseTable(lines: string[]): BodyBlock {
  const rows = lines.map((line) =>
    line
      .slice(1, -1)
      .split(/(?<!\\)\|/)
      .map((cell) => cell.trim().replaceAll('\\|', '|')),
  )
  const headed = rows[1]?.every((cell) => cell === '---') ?? false
  return headed
    ? { type: 'table', head: rows[0], rows: rows.slice(2) }
    : { type: 'table', head: null, rows }
}

// 本文は、コード以外は1行に1つのブロックで書かれている。
export function parseBody(body: string): BodyBlock[] {
  const lines = body.split('\n')
  const blocks: BodyBlock[] = []
  let index = 0
  while (index < lines.length) {
    const line = lines[index]
    const heading = HEADING.exec(line)
    if (FENCE.test(line)) {
      // 長い本文では、囲みの途中で切れている。
      const close = lines.indexOf(line, index + 1)
      const end = close === -1 ? lines.length : close
      blocks.push({ type: 'code', text: lines.slice(index + 1, end).join('\n') })
      index = end + 1
    } else if (ITEM.test(line)) {
      const items = takeWhile(lines, index, ITEM)
      blocks.push({ type: 'list', items: items.map(parseItem) })
      index += items.length
    } else if (ROW.test(line)) {
      const rows = takeWhile(lines, index, ROW)
      blocks.push(parseTable(rows))
      index += rows.length
    } else {
      if (heading) blocks.push({ type: 'heading', level: heading[1].length, text: heading[2] })
      else if (line !== '') blocks.push({ type: 'paragraph', text: line.replace(ESCAPE, '') })
      index += 1
    }
  }
  return blocks
}
