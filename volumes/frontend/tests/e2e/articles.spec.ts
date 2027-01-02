import { expect, test } from '@playwright/test'

import { clickAndWaitForSave } from './save'

import type { Page } from '@playwright/test'

function findArticles(page: Page) {
  return page.getByRole('list', { name: /記事$/ }).getByRole('listitem')
}

test('すべての記事を、続きを読み込みながら読み進められること', async ({ page }) => {
  const articles = findArticles(page)

  await page.goto('/article')
  await expect(articles.first()).toBeVisible()
  const count = await articles.count()

  await page.getByRole('button', { name: '続きを読み込む' }).click()
  await expect(articles.nth(count)).toBeVisible()
})

test('言葉で検索すると合う記事だけが並び、検索をやめると元に戻ること', async ({ page }) => {
  const articles = findArticles(page)
  const search = page.getByRole('searchbox', { name: '検索' })
  const results = page.getByRole('list', { name: '記事', exact: true }).getByRole('listitem')

  await page.goto('/article')
  await expect(articles.first()).toBeVisible()
  const titles = await articles.getByRole('link').allTextContents()
  // 検索できるのは100文字まで。
  await search.fill(titles[0].slice(0, 100))
  await search.press('Enter')
  await expect(results.first().getByRole('link')).toHaveText(titles[0])
  await expect(results.getByRole('link')).not.toHaveText(titles)

  await search.clear()
  await search.press('Enter')
  await expect(results).toHaveCount(0)
  await expect(articles.getByRole('link')).toHaveText(titles)
})

test('情報源と「未読だけ」で絞り込め、画面を開き直しても絞り込みが残ること', async ({ page }) => {
  const articles = findArticles(page)
  const unread = page.getByRole('checkbox', { name: '未読だけ' })
  const sources = page.getByRole('combobox', { name: '情報源' })
  const narrowedList = page.getByRole('list', { name: '記事', exact: true })
  const readArticles = articles.filter({ has: page.getByRole('button', { name: /^未読に戻す/ }) })

  await page.goto('/article')
  await unread.check()
  await expect(readArticles).toHaveCount(0)
  await expect(articles.first()).toBeVisible()

  // 未読の記事がある情報源を選ぶ。
  const shownTexts = (await articles.first().innerText()).split(/[\n、]/)
  // 選択肢は記事とは別に届く。
  await expect(sources.getByRole('option').nth(1)).toBeAttached()
  const names = await sources.getByRole('option').allTextContents()
  const name = names.find((name) => shownTexts.includes(name)) ?? ''
  expect(name).not.toBe('')
  await sources.selectOption(name)
  const expectNarrowed = async () => {
    await expect(narrowedList).toBeVisible()
    await expect(articles.filter({ hasNotText: name })).toHaveCount(0)
    await expect(readArticles).toHaveCount(0)
  }
  await expectNarrowed()

  const value = await sources.inputValue()
  await page.reload()
  await expect(unread).toBeChecked()
  await expect(sources).toHaveValue(value)
  await expectNarrowed()
})

test(
  '記事の一覧を読み進めて記事を開き、戻ると、読んでいた位置から続けられること',
  { tag: '@mobile' },
  async ({ page }) => {
    const title = '読み進めた先の記事'
    const article = page.getByRole('link', { name: title })

    await page.goto('/article')
    await page.getByRole('button', { name: '続きを読み込む' }).click()
    await article.click()
    await expect(page.getByRole('heading', { name: title, level: 1 })).toBeVisible()

    await page.getByRole('link', { name: '戻る' }).click()
    await expect(page.getByRole('heading', { name: 'すべての記事', level: 1 })).toBeVisible()
    await expect(article).toBeInViewport()
  },
)

test('記事を開かずに既読にし、未読に戻せること', async ({ page }) => {
  const title = '既読と未読を切り替える記事'
  const article = page.getByRole('link', { name: title })
  const unread = page.getByRole('checkbox', { name: '未読だけ' })
  const readArticles = page.getByRole('button', { name: /^未読に戻す/ })

  await page.goto('/article')
  await clickAndWaitForSave(page.getByRole('button', { name: `既読にする: ${title}` }))
  await unread.check()
  await expect(readArticles).toHaveCount(0)
  await expect(findArticles(page).first()).toBeVisible()
  await expect(article).toHaveCount(0)

  await unread.uncheck()
  await clickAndWaitForSave(page.getByRole('button', { name: `未読に戻す: ${title}` }))
  await unread.check()
  await expect(readArticles).toHaveCount(0)
  await expect(article).toBeVisible()
})

test('日本語訳のある記事で、原文と日本語を切り替え、詳しい要点を開けること', async ({ page }) => {
  const original = page.getByText('This is the original text.')
  const translation = page.getByText('日本語に訳した本文')
  const languages = page.getByRole('radiogroup', { name: '本文の言語' })

  await page.goto('/article')
  await page.getByRole('link', { name: '日本語訳のある記事' }).click()
  await expect(translation).toBeVisible()

  await languages.getByText('原文').click()
  await expect(original).toBeVisible()
  await expect(translation).toBeHidden()

  await languages.getByText('日本語').click()
  await expect(translation).toBeVisible()
  await expect(original).toBeHidden()

  await page.getByRole('button', { name: '詳しい要点' }).click()
  await expect(page.getByRole('region', { name: '詳しい要点' })).toContainText('詳しい要点の1つ目')
})
