import { expect, test } from '@playwright/test'

import { openScreen } from './navigation'

test('情報源を登録し、名前を変え、休止して再開できること', async ({ page }) => {
  const sourcesHeading = page.getByRole('heading', { name: '情報源', level: 1, exact: true })

  await page.goto('/source')
  await page.getByRole('link', { name: '情報源を登録する' }).click()
  await page.getByRole('textbox', { name: '名前' }).fill('登録した情報源')
  await page.getByRole('textbox', { name: 'URL' }).fill('https://example.com/registered.xml')
  await page.getByRole('button', { name: '登録する' }).click()
  await expect(sourcesHeading).toBeVisible()

  await page.getByRole('button', { name: '登録した情報源の操作' }).click()
  await page.getByRole('menuitem', { name: '変更' }).click()
  await page.getByRole('textbox', { name: '名前' }).fill('名前を変えた情報源')
  await page.getByRole('button', { name: '変更する' }).click()
  await expect(sourcesHeading).toBeVisible()

  const source = page.getByRole('region', { name: '名前を変えた情報源' })
  const menu = page.getByRole('button', { name: '名前を変えた情報源の操作' })
  await expect(source).toBeVisible()
  await menu.click()
  await page.getByRole('menuitem', { name: '休止する' }).click()
  await expect(source.getByText('休止中')).toBeVisible()

  await menu.click()
  await page.getByRole('menuitem', { name: '再開する' }).click()
  await expect(source.getByText('休止中')).toBeHidden()
})

test('情報源を削除すると、消える件数を確かめたうえで、記事も一覧から消えること', async ({
  page,
}) => {
  const articles = page.getByRole('link', { name: /^情報源と消える記事/ })

  await page.goto('/article')
  await expect(articles).toHaveCount(2)

  await openScreen(page, '情報源')
  await page.getByRole('button', { name: '削除する情報源の操作' }).click()
  await page.getByRole('menuitem', { name: '削除' }).click()
  const dialog = page.getByRole('dialog', { name: '「削除する情報源」を削除しますか？' })
  await expect(dialog).toContainText('この情報源だけから集めた記事 2件')
  await dialog.getByRole('button', { name: '削除する' }).click()
  await expect(page.getByText('「削除する情報源」を削除しました')).toBeVisible()

  await openScreen(page, 'すべての記事')
  await expect(page.getByRole('list', { name: /の記事$/ }).first()).toBeVisible()
  await expect(articles).toHaveCount(0)
})

test('サイトを除外すると、そのサイトの記事が消え、除外を外せること', async ({ page }) => {
  const domain = 'excluded.example.com'
  const article = page.getByRole('link', { name: '除外するサイトの記事' })

  await page.goto('/article')
  await expect(article).toBeVisible()

  await openScreen(page, '情報源')
  await page.getByRole('textbox', { name: '除外するサイトのドメインか URL' }).fill(domain)
  await page.getByRole('button', { name: '除外する', exact: true }).click()
  const dialog = page.getByRole('dialog', { name: `${domain} の記事を除外しますか？` })
  await expect(dialog).toContainText('すでにある記事 1件')
  await dialog.getByRole('button', { name: '除外する' }).click()
  await expect(page.getByText(`${domain} を除外しました`)).toBeVisible()

  await openScreen(page, 'すべての記事')
  await expect(page.getByRole('list', { name: /の記事$/ }).first()).toBeVisible()
  await expect(article).toHaveCount(0)

  await openScreen(page, '情報源')
  await page.getByRole('button', { name: `${domain}の除外を外す` }).click()
  await expect(page.getByText(`${domain} の除外を外しました`)).toBeVisible()
  await expect(page.getByText('除外しているサイトはありません')).toBeVisible()
})
