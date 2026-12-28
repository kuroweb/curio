'use client'

import { useState } from 'react'

import { Button, Menu } from '@mantine/core'

import classes from './ArticleContents.module.css'

const HEADINGS = '[data-article-body] :is(h2, h3, h4, h5, h6)'

export function ArticleContents() {
  const [headings, setHeadings] = useState<{ key: number; element: HTMLElement }[]>([])
  const [moved, setMoved] = useState(false)

  // 原文と日本語で見出しが変わるので、開くたびに、表示している本文から読む。
  const read = () => {
    const elements = [...document.querySelectorAll<HTMLElement>(HEADINGS)]
    setHeadings(elements.map((element, key) => ({ key, element })))
    setMoved(false)
  }
  const moveTo = (heading: HTMLElement) => {
    setMoved(true)
    // 折りたたんだ中の見出しは、開かないと移れない。
    for (const details of document.querySelectorAll('details')) {
      if (details.contains(heading)) details.open = true
    }
    heading.scrollIntoView()
    heading.focus({ preventScroll: true })
  }

  return (
    <Menu position='bottom-start' width={320} returnFocus={!moved} onOpen={read}>
      <Menu.Target>
        <Button variant='default' size='sm'>
          目次
        </Button>
      </Menu.Target>
      <Menu.Dropdown className={classes.dropdown}>
        {headings.map(({ key, element }) => (
          <Menu.Item
            key={key}
            className={classes.item}
            data-level={element.localName}
            onClick={() => moveTo(element)}
          >
            {element.textContent}
          </Menu.Item>
        ))}
      </Menu.Dropdown>
    </Menu>
  )
}
