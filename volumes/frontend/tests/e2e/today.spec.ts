import { expect, test } from '@playwright/test'

import { clickAndWaitForSave } from './save'

test('「今日」を開くと、紙面の見出しと要約を読めること', async ({ page }) => {
  await page.goto('/')

  await expect(page.getByRole('heading', { name: '今日', level: 1 })).toBeVisible()
  const topic = page.getByRole('main').getByRole('article').first()
  await expect(topic.getByRole('heading')).toHaveText(/\S/)
  await expect(topic.getByRole('paragraph').first()).toHaveText(/\S/)
})

test(
  '紙面の話題を押すと記事の本文を読め、戻ると既読になっていること',
  { tag: '@mobile' },
  async ({ page }, { project }) => {
    const headline = `開く話題（${project.name}）`

    await page.goto('/')
    await expect(page.getByRole('button', { name: `既読にする: ${headline}` })).toBeVisible()
    await clickAndWaitForSave(page.getByRole('link', { name: headline }))
    await expect(
      page.getByRole('heading', { name: `話題から開く記事（${project.name}）`, level: 1 }),
    ).toBeVisible()
    await expect(page.getByText('話題から開いた記事の本文')).toBeVisible()

    await page.getByRole('link', { name: '戻る' }).click()
    await expect(page.getByRole('heading', { name: '今日', level: 1 })).toBeVisible()
    await expect(page.getByRole('button', { name: `未読に戻す: ${headline}` })).toBeVisible()

    // 画面は保存を待たずに既読にするので、開き直して確かめる。
    await page.reload()
    await expect(page.getByRole('button', { name: `未読に戻す: ${headline}` })).toBeVisible()
  },
)
