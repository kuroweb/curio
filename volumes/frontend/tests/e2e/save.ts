import type { Locator } from '@playwright/test'

// 既読と「あとで読む」は、保存を待たずに画面が変わる。
export async function clickAndWaitForSave(target: Locator) {
  const saved = target
    .page()
    .waitForResponse(
      (response) => response.url().includes('/api/') && response.request().method() !== 'GET',
    )
  await target.click()
  await saved
}
