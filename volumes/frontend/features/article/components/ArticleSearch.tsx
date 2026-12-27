'use client'

import { useState } from 'react'

import { Button, Group, TextInput } from '@mantine/core'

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
      onSubmit={(event) => {
        event.preventDefault()
        onSearch(text.trim())
      }}
    >
      <Group gap='xs' wrap='nowrap'>
        <TextInput
          type='search'
          aria-label='検索'
          placeholder='題名や本文の言葉'
          maxLength={MAX_LENGTH}
          enterKeyHint='search'
          flex={1}
          value={text}
          data-reading-search
          onChange={(event) => setText(event.currentTarget.value)}
        />
        <Button type='submit' variant='default'>
          検索
        </Button>
      </Group>
    </form>
  )
}
