import { expect, test } from '@playwright/test'

test(
  '紙面一覧から過去の紙面を開き、前と次の日へ移れること',
  { tag: '@mobile' },
  async ({ page }) => {
    const heading = page.getByRole('heading', { level: 1 })
    // 上のナビゲーションには、開発サーバーだけに出る Next.js のボタンが重なる。
    const neighbors = page.getByRole('navigation', { name: '前後の紙面（下）' })
    const topics = page.getByRole('main').getByRole('article')

    await page.goto('/article/edition')
    await expect(heading).toHaveText('紙面一覧')
    // 前と次のどちらにも紙面がある、新しいほうから2つ目を開く。
    await page
      .getByRole('list', { name: /の紙面$/ })
      .getByRole('link')
      .nth(1)
      .click()
    await expect(heading).toHaveText(/の紙面$/)
    await expect(topics.first()).toBeVisible()
    const opened = (await heading.textContent()) ?? ''

    await neighbors.getByRole('link', { name: /^前の日/ }).click()
    await expect(heading).not.toHaveText(opened)
    await expect(heading).toHaveText(/の紙面$/)
    await expect(topics.first()).toBeVisible()

    await neighbors.getByRole('link', { name: /^次の日/ }).click()
    await expect(heading).toHaveText(opened)
    await expect(topics.first()).toBeVisible()
  },
)
