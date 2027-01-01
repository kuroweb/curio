import { expect } from '@playwright/test'

import type { Page } from '@playwright/test'

export async function openScreen(page: Page, name: string) {
  const navigation = page.getByRole('navigation', { name: 'メイン' })
  await navigation.getByRole('link', { name, exact: true }).click()
  await expect(page.getByRole('heading', { name, level: 1, exact: true })).toBeVisible()
}
