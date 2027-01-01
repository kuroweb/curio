import { expect, test } from '@playwright/test'

import { openScreen } from './navigation'
import { clickAndWaitForSave } from './save'

test('記事を「あとで読む」に入れると一覧に並び、外せること', async ({ page }) => {
  const title = '「あとで読む」に入れる記事'
  const savedArticles = page.getByRole('list', { name: 'あとで読む記事' })

  await page.goto('/article')
  await clickAndWaitForSave(page.getByRole('button', { name: `あとで読む: ${title}` }))
  await openScreen(page, 'あとで読む')
  await expect(savedArticles.getByRole('link', { name: title })).toBeVisible()

  await clickAndWaitForSave(page.getByRole('button', { name: `「あとで読む」から外す: ${title}` }))
  await openScreen(page, 'すべての記事')
  await openScreen(page, 'あとで読む')
  await expect(page.getByText('あとで読む記事はありません')).toBeVisible()
})
