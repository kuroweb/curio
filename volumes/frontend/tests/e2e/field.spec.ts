import { expect, test } from '@playwright/test'

import { openScreen } from './navigation'

test('タグを追加し、紙面で重視するタグに選んで保存すると、開き直しても残ること', async ({
  page,
}) => {
  const name = '追加したタグ'

  await page.goto('/article/field')
  await page.getByRole('textbox', { name: '追加するタグの名前' }).fill(name)
  await page.getByRole('button', { name: '追加する' }).click()
  await expect(page.getByText(`「${name}」を追加しました`)).toBeVisible()

  await openScreen(page, '紙面の設定')
  const fields = page.getByRole('group', { name: '重視するタグ' })
  await fields.getByRole('button', { name, pressed: false }).click()
  await page.getByRole('button', { name: '保存する' }).click()
  await expect(page.getByText('保存しました')).toBeVisible()

  await page.reload()
  await expect(fields.getByRole('button', { name, pressed: true })).toBeVisible()
})
