import { useEffect, useEffectEvent, useLayoutEffect } from 'react'

const STATE_KEY = 'curioReturn'
const ITEM = '[data-reading-item]'
const LINK = '[data-reading-link]'

interface Position {
  names: string[]
  scrollY: number
  itemIndex: number
}

const snapshots = new Map<string, unknown>()
const shownNames = new Set<string>()
// 開いた画面のパスと、開いた元の画面のパス。
const origins = new Map<string, string>()
// 同じ画面の中で切り替えた一覧の、離れたときの位置と、最後に切り替えた先。
const leftScrollYs = new Map<string, number>()
let switchedTo: string | null = null

function readPosition(): Position | null {
  if (typeof window === 'undefined') return null
  return (window.history.state as Record<string, Position> | null)?.[STATE_KEY] ?? null
}

// ブラウザの履歴で戻ったときと、同じ画面の中で前の一覧へ切り替えたときだけ値を返す。
// 新しく開いた画面では、古い内容を見せないよう null を返す。
export function readSnapshot<T>(name: string): T | null {
  const switchedBack = switchedTo === name && leftScrollYs.has(name)
  if (!switchedBack && !readPosition()?.names.includes(name)) return null
  return (snapshots.get(name) as T | undefined) ?? null
}

export function forgetSnapshots() {
  snapshots.clear()
  forgetSwitchedLists()
}

export function switchList(name: string) {
  for (const shown of shownNames) leftScrollYs.set(shown, window.scrollY)
  switchedTo = name
}

export function forgetSwitchedLists() {
  leftScrollYs.clear()
  switchedTo = null
}

export function useSwitchedPosition(name: string, scrollToListTop: () => void) {
  const showFromTop = useEffectEvent(scrollToListTop)

  // 描画の前に動かし、入ってくる一覧を、はじめからその位置で見せる。
  useLayoutEffect(() => {
    // 絞り込みやナビゲーションで一覧が替わったら、覚えた位置は、最後に見た位置でなくなる。
    if (switchedTo !== name) {
      forgetSwitchedLists()
      return
    }
    const scrollY = leftScrollYs.get(name)
    if (scrollY === undefined) showFromTop()
    else window.scrollTo(0, scrollY)
  }, [name])
}

export function useSnapshot(name: string | undefined, value: unknown) {
  useEffect(() => {
    if (name !== undefined) snapshots.set(name, value)
  }, [name, value])

  useEffect(() => {
    if (name === undefined) return
    shownNames.add(name)
    return () => {
      shownNames.delete(name)
    }
  }, [name])
}

export function recordOpenedPath(path: string) {
  const from = window.location.pathname
  // 記事から記事へ続けて進んでも、最初の画面を元の画面とする。
  origins.set(path, origins.get(from) ?? from)
}

export function findOrigin(path: string): string | undefined {
  return origins.get(path)
}

// 同じタブの別の画面から開いたか。直接開いたときと再読み込みしたときは、戻る画面がないとみなす。
export function wasOpenedFromPage(path: string): boolean {
  return origins.has(path)
}

function savePosition(event: MouseEvent) {
  const item = event.target instanceof Element ? event.target.closest(ITEM) : null
  const position: Position = {
    names: [...shownNames],
    scrollY: window.scrollY,
    itemIndex: item === null ? -1 : [...document.querySelectorAll(ITEM)].indexOf(item),
  }
  window.history.replaceState({ ...window.history.state, [STATE_KEY]: position }, '')
}

export function useReturnPosition() {
  useEffect(() => {
    document.addEventListener('click', savePosition, true)
    return () => document.removeEventListener('click', savePosition, true)
  }, [])

  useEffect(() => {
    const position = readPosition()
    if (!position?.names.every((name) => snapshots.has(name))) return

    // 記事の見せ方はブラウザの保存領域から描画のあとに読むので、並びの高さが決まるのを待つ。
    const frame = requestAnimationFrame(() => {
      const item = document.querySelectorAll<HTMLElement>(ITEM)[position.itemIndex]
      const target = item?.querySelector<HTMLElement>(LINK) ?? item
      target?.focus({ preventScroll: true })
      window.scrollTo(0, position.scrollY)
    })
    return () => cancelAnimationFrame(frame)
  }, [])
}
