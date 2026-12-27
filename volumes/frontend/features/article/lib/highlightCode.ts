import { common, createLowlight } from 'lowlight'

const lowlight = createLowlight(common)
lowlight.registerAlias({ bash: ['shellscript'] })

// 知らない言語なら null。
export function highlightCode(code: string, language: string) {
  return lowlight.registered(language) ? lowlight.highlight(language, code).children : null
}
