import { expect, test } from '@playwright/test'

test('タブを作ってタグと情報源を選ぶと、当たる記事だけが並ぶこと', async ({ page }) => {
  const articles = page.getByRole('list', { name: '記事', exact: true })

  await page.goto('/article')
  await page.getByRole('button', { name: 'タブを編集' }).click()
  await page.getByRole('button', { name: 'タブを追加する' }).click()
  await page.getByRole('textbox', { name: '名前' }).fill('作ったタブ')
  await page.getByRole('button', { name: 'タブに選ぶタグ' }).click()
  await page.getByRole('button', { name: 'タブに選ぶ情報源' }).click()
  await page.getByRole('button', { name: '保存する' }).click()

  await page.getByRole('tab', { name: '作ったタブ' }).click()
  await expect(articles.getByRole('link', { name: 'タグでタブに入る記事' })).toBeVisible()
  await expect(articles.getByRole('link', { name: '情報源でタブに入る記事' })).toBeVisible()
  await expect(articles.getByRole('listitem')).toHaveCount(2)
})
