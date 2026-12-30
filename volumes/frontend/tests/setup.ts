import '@testing-library/jest-dom/vitest'
import { cleanup } from '@testing-library/react'
import { afterEach, vi } from 'vitest'

afterEach(() => {
  cleanup()
  // 前のテストで開いた画面に、履歴で戻ったとみなさないようにする。
  if (typeof window !== 'undefined') window.history.replaceState(null, '')
})

// jsdom にない API のうち、Mantine の部品が使うもの。ESLint の設定のテストは node で動き、window がない。
if (typeof window !== 'undefined') {
  window.matchMedia = vi.fn((query: string) => ({
    matches: false,
    media: query,
    onchange: null,
    addListener: () => {},
    removeListener: () => {},
    addEventListener: () => {},
    removeEventListener: () => {},
    dispatchEvent: () => false,
  }))
  window.scrollTo = () => {}
  Element.prototype.scrollTo = () => {}
  Element.prototype.animate = vi.fn()
  window.ResizeObserver = class {
    observe() {}
    unobserve() {}
    disconnect() {}
  }
}
