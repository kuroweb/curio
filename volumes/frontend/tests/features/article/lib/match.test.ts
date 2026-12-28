import { describe, expect, it } from 'vitest'

import { splitByMatch } from '@/features/article/lib/match'

function matches(text: string, query: string): string[] {
  const parts = splitByMatch(text, query)
  expect(parts.map((part) => part.text).join('')).toBe(text)
  return parts.filter(({ matched }) => matched).map((part) => part.text)
}

describe('splitByMatch', () => {
  it('合った言葉をすべて、元の文字のまま分けること', () => {
    expect(splitByMatch('検索とRubyの検索', '検索')).toEqual([
      { start: 0, text: '検索', matched: true },
      { start: 2, text: 'とRubyの', matched: false },
      { start: 8, text: '検索', matched: true },
    ])
  })

  it('大文字と小文字、英数字とカタカナの全角と半角を区別しないこと', () => {
    expect(matches('ＲｕｂｙとRUBY', 'ruby')).toEqual(['Ｒｕｂｙ', 'RUBY'])
    expect(matches('古いｻｰﾊﾞｰの話', 'サーバー')).toEqual(['ｻｰﾊﾞｰ'])
    expect(matches('サーバー', 'ｻｰﾊﾞｰ')).toEqual(['サーバー'])
  })

  it('英数字の言葉は、単語の先頭からだけ合わせ、日本語は途中からでも合わせること', () => {
    expect(matches('He said AI is available on Rails', 'ai rail')).toEqual(['AI', 'Rail'])
    expect(matches('最新AIエージェント', 'aiエ')).toEqual(['AIエ'])
    expect(matches('全文検索', '検索')).toEqual(['検索'])
  })

  it('空白で区切った言葉をそれぞれ合わせ、重なりはつなげること', () => {
    expect(matches('RubyGems と 索引', 'ruby　rubygems 索引')).toEqual(['RubyGems', '索引'])
  })

  it('記号を文字のまま合わせること', () => {
    expect(matches('Next.js と C++ と Next js', 'next.js c++')).toEqual(['Next.js', 'C++'])
  })

  it('空白だけの言葉には合わせないこと', () => {
    expect(matches('記事 の題名', ' 　')).toEqual([])
  })
})
