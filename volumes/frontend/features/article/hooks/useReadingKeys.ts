import { useEffect } from 'react'

import { isShortcut } from '../lib/keyEvent'

const ITEM = '[data-reading-item]'
const LINK = '[data-reading-link]'
const PAGE = '[data-reading-page]'

function currentItem(): HTMLElement | null {
  return document.activeElement?.closest<HTMLElement>(ITEM) ?? null
}

function focusItem(item: HTMLElement | undefined) {
  if (item === undefined) return
  const target = item.querySelector<HTMLElement>(LINK) ?? item
  target.focus()
}

function move(step: 1 | -1) {
  const items = [...document.querySelectorAll<HTMLElement>(ITEM)]
  const current = currentItem()
  if (current !== null) {
    focusItem(items[items.indexOf(current) + step])
    return
  }
  // 途中まで読み進めてから押しても、先頭まで戻さない。
  focusItem(items.find((item) => item.getBoundingClientRect().top >= 0) ?? items.at(-1))
}

function click(selector: string) {
  const target = currentItem() ?? document.querySelector<HTMLElement>(PAGE)
  target?.querySelector<HTMLElement>(selector)?.click()
}

export function useReadingKeys(onHelp: () => void) {
  useEffect(() => {
    const handleKeyDown = (event: KeyboardEvent) => {
      if (!isShortcut(event)) return
      if (event.repeat && event.key !== 'j' && event.key !== 'k') return

      if (event.key === 'j') move(1)
      else if (event.key === 'k') move(-1)
      else if (event.key === 'm') click('[data-reading-read]')
      else if (event.key === 's') click('[data-reading-save]')
      else if (event.key === 'v') click('[data-reading-original]')
      else if (event.key === '?') onHelp()
      else return
      event.preventDefault()
    }

    document.addEventListener('keydown', handleKeyDown)
    return () => document.removeEventListener('keydown', handleKeyDown)
  }, [onHelp])
}
