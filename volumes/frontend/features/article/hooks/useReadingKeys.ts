import { useEffect } from 'react'

const ITEM = '[data-reading-item]'
const LINK = '[data-reading-link]'

function isTyping(target: EventTarget | null): boolean {
  return (
    target instanceof HTMLElement &&
    (target.isContentEditable || target.matches('input:not([type=checkbox]), textarea, select'))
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

export function useReadingKeys() {
  useEffect(() => {
    const handleKeyDown = (event: KeyboardEvent) => {
      if (event.defaultPrevented || event.isComposing) return
      if (event.ctrlKey || event.metaKey || event.altKey || event.shiftKey) return
      if (isTyping(event.target) || document.querySelector('[role=dialog]') !== null) return

      if (event.key === 'j') move(1)
      else if (event.key === 'k') move(-1)
      else if (event.key === 'm' && !event.repeat) {
        currentItem()?.querySelector<HTMLElement>('[data-reading-toggle]')?.click()
      } else return
      event.preventDefault()
    }

    document.addEventListener('keydown', handleKeyDown)
    return () => document.removeEventListener('keydown', handleKeyDown)
  }, [])
}
