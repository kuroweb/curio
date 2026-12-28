'use client'

import { useState } from 'react'

import { ActionIcon, TextInput } from '@mantine/core'

import { SearchIcon } from '@/components/ui/icons'

import classes from './ArticleSearch.module.css'

const MAX_LENGTH = 100

interface Props {
  query: string
  onSearch: (query: string) => void
}

export function ArticleSearch({ query, onSearch }: Props) {
  const [text, setText] = useState(query)
  const [shownQuery, setShownQuery] = useState(query)
  // ブラウザで戻ったときや、絞り込みを外したときに、入力欄を合わせる。
  if (query !== shownQuery) {
    setShownQuery(query)
    setText(query)
  }

  return (
    <form
      className={classes.form}
      onSubmit={(event) => {
        event.preventDefault()
        onSearch(text.trim())
      }}
    >
      <TextInput
        type='search'
        classNames={{ wrapper: classes.field }}
        aria-label='検索'
        placeholder='題名や本文の言葉'
        maxLength={MAX_LENGTH}
        enterKeyHint='search'
        value={text}
        data-reading-search
        data-autofocus
        rightSection={
          <ActionIcon
            type='submit'
            variant='subtle'
            color='gray'
            aria-label='検索する'
            className={classes.submit}
          >
            <SearchIcon />
          </ActionIcon>
        }
        onChange={(event) => setText(event.currentTarget.value)}
      />
    </form>
  )
}
