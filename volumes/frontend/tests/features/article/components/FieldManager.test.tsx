import { screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'

import { FieldManager } from '@/features/article/components/FieldManager'
import { render } from '@/tests/render'
import type { components } from '@/types/api-schema'

type ManagedField = components['schemas']['Article.ManagedField']

const PATH = '/api/v1/article/managed_fields'

function field(id: number, name: string, attributes: Partial<ManagedField> = {}): ManagedField {
  return { id, name, state: 'active', article_count: 1, aliases: [], ...attributes }
}

function stubApi(initial: ManagedField[], failures: Record<string, string> = {}) {
  let fields = initial
  const change = (id: number, attributes: Partial<ManagedField>) => {
    fields = fields.map((item) => (item.id === id ? { ...item, ...attributes } : item))
  }
  const fetchMock = vi.fn<typeof fetch>(async (input, init) => {
    const method = init?.method ?? 'GET'
    if (failures[method]) {
      const error = { code: 400, message: failures[method], details: [] }
      return Response.json({ error }, { status: 400 })
    }
    if (method === 'GET') return Response.json({ fields })
    const id = Number(String(input).split('/')[5])
    if (method === 'PATCH') change(id, JSON.parse(String(init?.body)) as { name: string })
    if (method === 'POST') fields = fields.filter((item) => item.id !== id)
    if (method === 'PUT') change(id, { state: 'excluded' })
    if (method === 'DELETE') change(id, { state: 'active' })
    return new Response(null, { status: 204 })
  })
  vi.stubGlobal('fetch', fetchMock)
  return () =>
    fetchMock.mock.calls
      .filter(([, init]) => init?.method && init.method !== 'GET')
      .map(([path, init]) => [init?.method, path, init?.body])
}

function section(name: string) {
  return within(screen.getByRole('region', { name }))
}

async function choose(name: string, item: string) {
  await userEvent.click(await screen.findByRole('button', { name: `${name}の操作` }))
  await userEvent.click(await screen.findByRole('menuitem', { name: item }))
}

async function openRename(name: string) {
  await choose(name, '名前を変える')
  const dialog = within(await screen.findByRole('dialog', { name: `「${name}」の名前を変える` }))
  const input = dialog.getByRole('textbox', { name: '新しい名前' })
  await userEvent.clear(input)
  return { dialog, input }
}

describe('FieldManager', () => {
  it('使っている分野、最近の記事にない分野、外した分野を、記事の数と一緒に分けて示すこと', async () => {
    stubApi([
      field(1, '料理', { article_count: 12, aliases: ['調理', '炊事'] }),
      field(2, '天文', { state: 'inactive', article_count: 3 }),
      field(3, '園芸', { state: 'excluded', article_count: 4 }),
    ])
    render(<FieldManager />)

    expect(await screen.findByText('同じ分野とみなす名前: 調理、炊事')).toBeInTheDocument()
    expect(section('使っている分野').getByRole('link', { name: '料理の記事12件' })).toHaveAttribute(
      'href',
      '/article?field=1',
    )
    expect(section('最近の記事にない分野').getByText('天文')).toBeInTheDocument()
    expect(section('外した分野').getByText('園芸')).toBeInTheDocument()
    expect(section('外した分野').getByText('4件')).toBeInTheDocument()
    expect(section('外した分野').queryByRole('link')).not.toBeInTheDocument()
  })

  it('分野がなければ、0件であることを示すこと', async () => {
    stubApi([])
    render(<FieldManager />)

    expect(await screen.findByText('使っている分野はありません')).toBeInTheDocument()
    expect(screen.getByText('外した分野はありません')).toBeInTheDocument()
  })

  it('名前を変え、結果を示して、そこへフォーカスを移すこと', async () => {
    const requests = stubApi([field(1, '調理')])
    render(<FieldManager />)

    const { dialog, input } = await openRename('調理')
    await userEvent.type(input, ' 料理 ')
    await userEvent.click(dialog.getByRole('button', { name: '変える' }))

    const result = await screen.findByText('「調理」の名前を「料理」に変えました')
    expect(result.closest('[role=status]')).toHaveFocus()
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
    expect(section('使っている分野').getByText('料理')).toBeInTheDocument()
    expect(requests()).toEqual([['PATCH', `${PATH}/1`, '{"name":"料理"}']])
  })

  it('空の名前、長すぎる名前、外した分野と同じ名前は、送らずに誤りを示すこと', async () => {
    const requests = stubApi([field(1, '調理'), field(2, '園芸', { state: 'excluded' })])
    render(<FieldManager />)

    const { dialog, input } = await openRename('調理')
    const submit = dialog.getByRole('button', { name: '変える' })
    await userEvent.click(submit)
    expect(input).toHaveAccessibleDescription('分野の名前を入力してください')
    expect(input).toHaveFocus()

    await userEvent.type(input, 'あ'.repeat(21))
    await userEvent.click(submit)
    expect(input).toHaveAccessibleDescription('分野の名前は20文字以内で入力してください')

    await userEvent.clear(input)
    await userEvent.type(input, '園芸')
    await userEvent.click(submit)
    expect(input).toHaveAccessibleDescription('「園芸」は外した分野にあります。先に戻してください')
    expect(requests()).toEqual([])
  })

  it('ほかの分野と同じ名前にすると、まとめることを示し、確かめてからまとめること', async () => {
    const requests = stubApi([field(1, 'Cooking', { article_count: 5 }), field(2, 'Home Cook')])
    render(<FieldManager />)

    const { dialog, input } = await openRename('Cooking')
    await userEvent.type(input, 'ｈｏｍｅcook')
    expect(dialog.getByText(/「Home Cook」はすでにあります/)).toBeInTheDocument()
    await userEvent.click(dialog.getByRole('button', { name: 'まとめる内容を確かめる' }))

    const merge = within(
      await screen.findByRole('dialog', { name: '「Cooking」をほかの分野にまとめる' }),
    )
    const select = merge.getByRole('combobox', { name: 'まとめる先' })
    expect(select).toHaveDisplayValue('Home Cook')
    expect(select).toHaveFocus()
    expect(merge.getByText('5件')).toBeInTheDocument()
    expect(merge.getByText('まとめると、元には戻せません。')).toBeInTheDocument()
    expect(requests()).toEqual([])

    await userEvent.click(merge.getByRole('button', { name: 'まとめる' }))
    expect(await screen.findByText('「Cooking」を「Home Cook」にまとめました')).toBeInTheDocument()
    expect(requests()).toEqual([['POST', `${PATH}/1/merge`, '{"into_id":2}']])
  })

  it('まとめる先には、自分と外した分野を出さず、選ぶまで送らないこと', async () => {
    const requests = stubApi([
      field(1, '調理'),
      field(2, '料理'),
      field(3, '天文', { state: 'inactive' }),
      field(4, '園芸', { state: 'excluded' }),
    ])
    render(<FieldManager />)

    await choose('調理', 'ほかの分野にまとめる')
    const dialog = within(await screen.findByRole('dialog'))
    const select = dialog.getByRole('combobox', { name: 'まとめる先' })
    expect(
      within(select)
        .getAllByRole('option')
        .map((option) => option.textContent),
    ).toEqual(['選んでください', '料理', '天文'])
    await userEvent.click(dialog.getByRole('button', { name: 'まとめる' }))

    expect(select).toHaveAccessibleDescription('まとめる先を選んでください')
    expect(requests()).toEqual([])
  })

  it('まとめるのをやめたら、何も変えずに閉じること', async () => {
    const requests = stubApi([field(1, '調理'), field(2, '料理')])
    render(<FieldManager />)

    await choose('調理', 'ほかの分野にまとめる')
    await userEvent.click(await screen.findByRole('button', { name: 'キャンセル' }))

    await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())
    expect(requests()).toEqual([])
  })

  it('外すと「外した分野」に移り、戻すと元に戻ること', async () => {
    const requests = stubApi([field(1, '料理')])
    render(<FieldManager />)

    await choose('料理', '外す')
    const excluded = await screen.findByText(/「料理」を外しました/)
    expect(excluded.closest('[role=status]')).toHaveFocus()
    await userEvent.click(section('外した分野').getByRole('button', { name: '料理を戻す' }))

    expect(await screen.findByText('「料理」を戻しました')).toBeInTheDocument()
    expect(section('使っている分野').getByText('料理')).toBeInTheDocument()
    expect(requests().map(([method, path]) => [method, path])).toEqual([
      ['PUT', `${PATH}/1/exclusion`],
      ['DELETE', `${PATH}/1/exclusion`],
    ])
  })

  it('変更に失敗したら、入力を残して、確認の中に理由を示すこと', async () => {
    stubApi([field(1, '調理')], { PATCH: 'なくなった分野です' })
    render(<FieldManager />)

    const { dialog, input } = await openRename('調理')
    await userEvent.type(input, '料理')
    await userEvent.click(dialog.getByRole('button', { name: '変える' }))

    expect(await dialog.findByRole('alert')).toHaveTextContent(
      '名前を変えられませんでした: なくなった分野です',
    )
    expect(input).toHaveValue('料理')
  })

  it('外せなければ、理由を示して一覧に残すこと', async () => {
    stubApi([field(1, '料理')], { PUT: '失敗' })
    render(<FieldManager />)

    await choose('料理', '外す')

    expect(await screen.findByRole('alert')).toHaveTextContent('外せませんでした: 失敗')
    expect(section('使っている分野').getByText('料理')).toBeInTheDocument()
  })

  it('最近の記事にない分野が多ければ、先頭だけを示し、残りは押してから出すこと', async () => {
    stubApi(
      Array.from({ length: 12 }, (_, index) => field(index, `分野${index}`, { state: 'inactive' })),
    )
    render(<FieldManager />)

    expect(await screen.findAllByRole('listitem')).toHaveLength(10)
    await userEvent.click(screen.getByRole('button', { name: '残りの2個も表示する' }))

    expect(screen.getAllByRole('listitem')).toHaveLength(12)
  })

  it('読み込めなければ、0件と区別して示すこと', async () => {
    stubApi([], { GET: '失敗' })
    render(<FieldManager />)

    expect(await screen.findByRole('alert')).toHaveTextContent('分野を読み込めません: 失敗')
    expect(screen.queryByText('使っている分野はありません')).not.toBeInTheDocument()
  })
})
