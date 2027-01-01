import { expect, test } from '@playwright/test'

test('記事を「あとで読む」に入れると一覧に並び、外せること', async ({ page }) => {
  const title = '「あとで読む」に入れる記事'
  const navigation = page.getByRole('navigation', { name: 'メイン' })
  const savedArticles = page.getByRole('list', { name: 'あとで読む記事' })

  await page.goto('/article')
  await page.getByRole('button', { name: `あとで読む: ${title}` }).click()
  await navigation.getByRole('link', { name: 'あとで読む' }).click()
  await expect(savedArticles.getByRole('link', { name: title })).toBeVisible()

  await page.getByRole('button', { name: `「あとで読む」から外す: ${title}` }).click()
  await navigation.getByRole('link', { name: 'すべての記事' }).click()
  await expect(page.getByRole('heading', { name: 'すべての記事', level: 1 })).toBeVisible()
  await navigation.getByRole('link', { name: 'あとで読む' }).click()
  await expect(page.getByText('あとで読む記事はありません')).toBeVisible()
})
