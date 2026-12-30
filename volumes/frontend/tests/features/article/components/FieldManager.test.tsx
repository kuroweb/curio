import { screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'

import { FieldManager } from '@/features/article/components/FieldManager'
import { render } from '@/tests/render'
import type { components } from '@/types/api-schema'

type ManagedField = components['schemas']['Article.ManagedField']

const PATH = '/api/v1/article/managed_fields'
const TABS_PATH = '/api/v1/article/field_tab_setting'

function field(id: number, name: string, attributes: Partial<ManagedField> = {}): ManagedField {
  return { id, name, active: true, excluded: false, article_count: 1, ...attributes }
}

function stubApi(
  initial: ManagedField[],
  failures: Record<string, string> = {},
  initialTabs: number[] = [],
) {
  let fields = initial
  let tabs = initialTabs
  const fetchMock = vi.fn<typeof fetch>(async (input, init) => {
    const method = init?.method ?? 'GET'
    if (failures[method]) {
      const error = { code: 409, message: failures[method], details: [] }
      return Response.json({ error }, { status: 409 })
    }
    if (input === TABS_PATH) {
      if (method === 'PUT') tabs = JSON.parse(String(init?.body)).field_ids
      const names = new Map(fields.map(({ id, name }) => [id, name]))
      return Response.json({ fields: tabs.map((id) => ({ id, name: names.get(id) })) })
    }
    if (method === 'GET') return Response.json({ fields })
    const body = JSON.parse(String(init?.body)) as Partial<ManagedField>
    if (method === 'POST') {
      const added = field(fields.length + 1, String(body.name), { article_count: 0 })
      fields = [...fields, added]
      return Response.json({ id: added.id, name: added.name }, { status: 201 })
    }
    const id = Number(String(input).split('/').at(-1))
    if (body.excluded) tabs = tabs.filter((tab) => tab !== id)
    fields = fields.map((item) => (item.id === id ? { ...item, ...body } : item))
    return Response.json({ id, name: fields.find((item) => item.id === id)?.name })
  })
  vi.stubGlobal('fetch', fetchMock)
  return () =>
    fetchMock.mock.calls
      .filter(([, init]) => init?.method && init.method !== 'GET')
      .map(([path, init]) => [init?.method, path, init?.body])
}

async function findRows(label: string) {
  return within(await screen.findByRole('list', { name: label }))
}

async function findResult(message: string) {
  const text = await screen.findByText(message)
  return screen.getAllByRole('status').find((status) => status.contains(text))
}

async function findTabs() {
  const group = within(await screen.findByRole('group', { name: 'タブに出す分野' }))
  return group.getAllByRole('button').map((button) => button.textContent)
}

async function toggleTab(name: string) {
  const group = within(await screen.findByRole('group', { name: 'タブに出す分野' }))
  await userEvent.click(group.getByRole('button', { name: new RegExp(`${name}$`) }))
}

async function saveTabs() {
  await userEvent.click(screen.getByRole('button', { name: '保存する' }))
}

async function add(name: string) {
  await userEvent.type(screen.getByRole('textbox', { name: '追加する分野の名前' }), name)
  await userEvent.click(screen.getByRole('button', { name: '追加する' }))
}

async function rename(from: string, to: string) {
  await userEvent.click(await screen.findByRole('button', { name: `${from}の名前を変更` }))
  const dialog = within(await screen.findByRole('dialog', { name: `「${from}」の名前を変更` }))
  const input = dialog.getByRole('textbox', { name: '新しい名前' })
  await userEvent.clear(input)
  if (to !== '') await userEvent.type(input, to)
  await userEvent.click(dialog.getByRole('button', { name: '変更する' }))
  return input
}

describe('FieldManager', () => {
  it('記事の数を示し、除外した分野を分け、絞り込みに出ない分野を見分けられること', async () => {
    stubApi([
      field(1, '料理', { article_count: 12 }),
      field(2, '天文', { active: false, article_count: 3 }),
      field(3, '園芸', { active: false, excluded: true, article_count: 4 }),
    ])
    render(<FieldManager />)

    const items = (await findRows('分野')).getAllByRole('listitem')
    expect(items).toHaveLength(2)
    expect(items[0]).toHaveTextContent('料理12件')
    expect(items[1]).toHaveTextContent('天文最近の記事にないので、絞り込みに出ません3件')
    const excluded = (await findRows('除外した分野')).getByRole('listitem')
    expect(excluded).toHaveTextContent('園芸4件')
    expect(excluded).not.toHaveTextContent('絞り込み')
  })

  it('分野がなければ、0件であることを示すこと', async () => {
    stubApi([])
    render(<FieldManager />)

    expect(await screen.findByText('分野はまだありません')).toBeInTheDocument()
    expect(screen.getByText('除外した分野はありません')).toBeInTheDocument()
  })

  it('追加し、結果を示してフォーカスを移し、入力を空にすること', async () => {
    const requests = stubApi([])
    render(<FieldManager />)

    await add('料理')

    expect(await findResult('「料理」を追加しました')).toHaveFocus()
    expect((await findRows('分野')).getByText('料理')).toBeInTheDocument()
    expect(screen.getByRole('textbox')).toHaveValue('')
    expect(requests()).toEqual([['POST', PATH, '{"name":"料理"}']])
  })

  it('空のまま追加したら、送らずに誤りを示すこと', async () => {
    const requests = stubApi([])
    render(<FieldManager />)

    await userEvent.click(screen.getByRole('button', { name: '追加する' }))

    expect(screen.getByRole('textbox')).toHaveAccessibleDescription('分野の名前を入力してください')
    expect(screen.getByRole('textbox')).toHaveFocus()
    expect(requests()).toEqual([])
  })

  it('追加を断られたら、理由を項目の下に示し、入力を残すこと', async () => {
    stubApi([field(1, '料理')], { POST: 'すでに登録されています' })
    render(<FieldManager />)

    await add('料理')

    await waitFor(() =>
      expect(screen.getByRole('textbox')).toHaveAccessibleDescription('すでに登録されています'),
    )
    expect(screen.getByRole('textbox')).toHaveValue('料理')
  })

  it('名前を変え、結果を示してフォーカスを移すこと', async () => {
    const requests = stubApi([field(1, '料理')])
    render(<FieldManager />)

    await rename('料理', '食')

    expect(await findResult('「料理」を「食」に変更しました')).toHaveFocus()
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
    expect((await findRows('分野')).getByText('食')).toBeInTheDocument()
    expect(requests()).toEqual([['PATCH', `${PATH}/1`, '{"name":"食"}']])
  })

  it('名前の変更を断られたら、理由を項目の下に示し、入力を残すこと', async () => {
    stubApi([field(1, '料理'), field(2, '園芸')], { PATCH: 'すでに登録されています' })
    render(<FieldManager />)

    const input = await rename('料理', '園芸')

    await waitFor(() => expect(input).toHaveAccessibleDescription('すでに登録されています'))
    expect(input).toHaveValue('園芸')
    expect(input).toHaveFocus()
  })

  it('名前の変更をやめたら、入力と誤りを、次に開いた分野に残さないこと', async () => {
    stubApi([field(1, '料理'), field(2, '園芸')], { PATCH: 'すでに登録されています' })
    render(<FieldManager />)
    await rename('料理', '食')
    await screen.findByText('すでに登録されています')
    await userEvent.click(screen.getByRole('button', { name: 'キャンセル' }))
    await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())

    await userEvent.click(screen.getByRole('button', { name: '園芸の名前を変更' }))

    expect(await screen.findByRole('textbox', { name: '新しい名前' })).toHaveValue('園芸')
    expect(screen.queryByText('すでに登録されています')).not.toBeInTheDocument()
  })

  it('追加の誤りを、ほかの操作のあとに残さないこと', async () => {
    stubApi([field(1, '料理')], { POST: 'すでに登録されています' })
    render(<FieldManager />)
    await add('料理')
    await screen.findByText('すでに登録されています')

    await userEvent.click(screen.getByRole('button', { name: '料理を除外する' }))

    expect(await screen.findByText('「料理」を除外しました')).toBeInTheDocument()
    expect(screen.queryByText('すでに登録されています')).not.toBeInTheDocument()
  })

  it('除外すると「除外した分野」に移り、戻すと元に戻ること', async () => {
    const requests = stubApi([field(1, '料理')])
    render(<FieldManager />)

    await userEvent.click(await screen.findByRole('button', { name: '料理を除外する' }))
    expect(await findResult('「料理」を除外しました')).toHaveFocus()
    expect((await findRows('除外した分野')).getByText('料理')).toBeInTheDocument()

    await userEvent.click(screen.getByRole('button', { name: '料理を戻す' }))
    expect(await screen.findByText('「料理」を戻しました')).toBeInTheDocument()
    expect((await findRows('分野')).getByText('料理')).toBeInTheDocument()
    expect(requests().map(([, , body]) => body)).toEqual([
      '{"excluded":true}',
      '{"excluded":false}',
    ])
  })

  it('除外できなければ、理由を示して一覧に残すこと', async () => {
    stubApi([field(1, '料理')], { PATCH: '失敗' })
    render(<FieldManager />)

    await userEvent.click(await screen.findByRole('button', { name: '料理を除外する' }))

    expect(await screen.findByRole('alert')).toHaveTextContent('除外できませんでした: 失敗')
    expect((await findRows('分野')).getByText('料理')).toBeInTheDocument()
  })

  it('タブに出す分野を、選んだ順の番号を付けて選び、保存するまで送らないこと', async () => {
    const fields = [field(1, '園芸'), field(2, '手芸', { active: false }), field(3, '料理')]
    const requests = stubApi(fields, {}, [3])
    render(<FieldManager />)

    expect(await findTabs()).toEqual(['＋園芸', '＋手芸', '1料理'])
    await toggleTab('手芸')
    await toggleTab('園芸')
    expect(await findTabs()).toEqual(['3園芸', '2手芸', '1料理'])
    await toggleTab('料理')
    expect(await findTabs()).toEqual(['2園芸', '1手芸', '＋料理'])
    expect(screen.getByRole('button', { name: /手芸$/ })).toHaveAttribute('aria-pressed', 'true')
    expect(screen.getByText('変更はまだ保存していません')).toBeInTheDocument()
    expect(requests()).toEqual([])

    await saveTabs()
    expect(await screen.findByText('保存しました')).toBeInTheDocument()
    expect(await findTabs()).toEqual(['2園芸', '1手芸', '＋料理'])
    expect(requests()).toEqual([['PUT', TABS_PATH, '{"field_ids":[2,1]}']])
  })

  it('除外した分野は、タブに出す分野の選択肢から消え、戻しても選ばれていないこと', async () => {
    stubApi([field(1, '園芸'), field(2, '料理')], {}, [2, 1])
    render(<FieldManager />)
    expect(await findTabs()).toEqual(['2園芸', '1料理'])

    await userEvent.click(screen.getByRole('button', { name: '料理を除外する' }))
    await findResult('「料理」を除外しました')
    expect(await findTabs()).toEqual(['1園芸'])
    expect(screen.queryByText('変更はまだ保存していません')).not.toBeInTheDocument()

    await userEvent.click(screen.getByRole('button', { name: '料理を戻す' }))
    await findResult('「料理」を戻しました')
    expect(await findTabs()).toEqual(['1園芸', '＋料理'])
  })

  it('タブに出す分野を保存できなければ、理由を示し、選んだ分野を残すこと', async () => {
    stubApi([field(1, '料理')], { PUT: '失敗' })
    render(<FieldManager />)

    await toggleTab('料理')
    await saveTabs()

    expect(await screen.findByRole('alert')).toHaveTextContent('保存できませんでした: 失敗')
    expect(await findTabs()).toEqual(['1料理'])
    expect(screen.getByText('変更はまだ保存していません')).toBeInTheDocument()
  })

  it('読み込めなければ、0件と区別して示すこと', async () => {
    stubApi([], { GET: '失敗' })
    render(<FieldManager />)

    expect(await screen.findByRole('alert')).toHaveTextContent('分野を読み込めません: 失敗')
    expect(screen.queryByText('分野はまだありません')).not.toBeInTheDocument()
  })
})
