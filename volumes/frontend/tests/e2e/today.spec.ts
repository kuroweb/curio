import { expect, test } from '@playwright/test'

test('「今日」を開くと、紙面の見出しと要約を読めること', async ({ page }) => {
  await page.goto('/')

  await expect(page.getByRole('heading', { name: '今日', level: 1 })).toBeVisible()
  const topic = page.getByRole('main').getByRole('article').first()
  await expect(topic.getByRole('heading')).toHaveText(/\S/)
  await expect(topic.getByRole('paragraph').first()).toHaveText(/\S/)
})
