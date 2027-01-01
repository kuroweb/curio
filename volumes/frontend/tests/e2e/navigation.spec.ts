import { expect, test } from '@playwright/test'

import { openScreen } from './navigation'

const MANAGEMENT_SCREENS = ['情報源', '記事のタグ', '紙面の設定', '稼働状況']

test('ナビゲーションから、主な画面へ移れること', { tag: '@mobile' }, async ({ page, isMobile }) => {
  await page.goto('/')
  for (const name of ['すべての記事', 'あとで読む']) await openScreen(page, name)

  if (!isMobile) {
    for (const name of [...MANAGEMENT_SCREENS, '紙面一覧', '今日']) await openScreen(page, name)
    return
  }

  const navigation = page.getByRole('navigation', { name: 'メイン' })
  for (const name of MANAGEMENT_SCREENS) {
    await navigation.getByRole('button', { name: 'その他' }).click()
    await page.getByRole('menuitem', { name }).click()
    await expect(page.getByRole('heading', { name, level: 1, exact: true })).toBeVisible()
  }
  await navigation.getByRole('link', { name: '紙面' }).click()
  await expect(page.getByRole('heading', { name: '今日', level: 1 })).toBeVisible()
})
