import { useEffect } from 'react'

const ITEM = '[data-reading-item]'
const LINK = '[data-reading-link]'
const PAGE = '[data-reading-page]'

function isTyping(target: EventTarget | null): boolean {
  return (
    target instanceof HTMLElement &&
    (target.isContentEditable ||
      target.matches('input:not([type=checkbox], [type=radio]), textarea, select'))
  )
}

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
      if (event.defaultPrevented || event.isComposing) return
      if (event.ctrlKey || event.metaKey || event.altKey) return
      if (isTyping(event.target) || document.querySelector('[role=dialog]') !== null) return
      if (event.repeat && event.key !== 'j' && event.key !== 'k') return

      if (event.key === 'j') move(1)
      else if (event.key === 'k') move(-1)
      else if (event.key === 'm') click('[data-reading-read]')
      else if (event.key === 's') click('[data-reading-save]')
      else if (event.key === 'v') click('[data-reading-original]')
      else if (event.key === '?') onHelp()
      else if (event.key === '/') {
        const search = document.querySelector<HTMLElement>('[data-reading-search]')
        if (search === null) return
        search.focus()
      } else return
      event.preventDefault()
    }

    document.addEventListener('keydown', handleKeyDown)
    return () => document.removeEventListener('keydown', handleKeyDown)
  }, [onHelp])
}
