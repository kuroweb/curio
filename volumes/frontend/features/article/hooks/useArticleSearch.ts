import { useCallback, useEffect, useState } from 'react'

import { usePathname } from 'next/navigation'

import { isShortcut } from '../lib/keyEvent'

export function useArticleSearch() {
  const pathname = usePathname()
  const [opened, setOpened] = useState(false)
  const [shownPathname, setShownPathname] = useState(pathname)
  // ブラウザで戻ったときに、移った先の画面に開いたまま残さない。
  if (pathname !== shownPathname) {
    setShownPathname(pathname)
    setOpened(false)
  }

  const open = useCallback(() => {
    const field = document.querySelector<HTMLElement>('[data-reading-search]')
    field?.focus()
    // 畳んで隠れている欄には、フォーカスが移らない。
    if (field === null || document.activeElement !== field) setOpened(true)
  }, [])
  const close = () => setOpened(false)

  useEffect(() => {
    const handleKeyDown = (event: KeyboardEvent) => {
      if (event.key !== '/' || event.repeat || !isShortcut(event)) return
      open()
      event.preventDefault()
    }

    document.addEventListener('keydown', handleKeyDown)
    return () => document.removeEventListener('keydown', handleKeyDown)
  }, [open])

  return { opened, open, close }
}
