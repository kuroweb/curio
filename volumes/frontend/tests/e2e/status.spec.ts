import { expect, test } from '@playwright/test'

test('稼働状況で、DB に接続できていることが分かること', async ({ page }) => {
  await page.goto('/status')

  await expect(page.getByRole('heading', { name: '稼働状況', level: 1 })).toBeVisible()
  await expect(page.getByText('接続できています')).toBeVisible()
})
