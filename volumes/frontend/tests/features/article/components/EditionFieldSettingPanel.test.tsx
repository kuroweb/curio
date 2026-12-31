import { screen, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'

import { EditionFieldSettingPanel } from '@/features/article/components/EditionFieldSettingPanel'
import { render } from '@/tests/render'
import type { components } from '@/types/api-schema'

type ManagedField = components['schemas']['Article.ManagedField']

const SETTING_PATH = '/api/v1/article/edition_field_setting'

interface Responses {
  settings: Response[]
  fields?: Response[]
}

function stubFetch({ settings, fields = [managedFields()] }: Responses) {
  const fetchMock = vi.fn<typeof fetch>(async (path) => {
    const responses = path === SETTING_PATH ? settings : fields
    return responses.shift() ?? Response.error()
  })
  vi.stubGlobal('fetch', fetchMock)
  return fetchMock
}

function setting(...names: string[]) {
  return Response.json({ names })
}

function field(name: string, attributes: Partial<ManagedField> = {}) {
  return { name, active: true, excluded: false, article_count: 1, ...attributes }
}

function managedFields(...items: (string | ReturnType<typeof field>)[]) {
  const fields = items.map((item, index) => ({
    id: index + 1,
    ...(typeof item === 'string' ? field(item) : item),
  }))
  return Response.json({ fields })
}

function failure(message: string) {
  return Response.json({ error: { code: 400, message, details: [] } }, { status: 400 })
}

async function findNames() {
  const group = await screen.findByRole('group', { name: '重視するタグ' })
  return within(group)
    .getAllByRole('button')
    .map((button) => button.textContent?.replace('＋', ''))
}

function chip(name: string) {
  return screen.getByRole('button', { name })
}

function toggle(name: string) {
  return userEvent.click(chip(name))
}

function save() {
  return userEvent.click(screen.getByRole('button', { name: '保存する' }))
}

function savedBodies(fetchMock: ReturnType<typeof stubFetch>) {
  return fetchMock.mock.calls
    .filter(([, init]) => init?.method === 'PUT')
    .map(([path, init]) => [path, init?.body])
}

describe('EditionFieldSettingPanel', () => {
  it('記事のタグを1つの一覧に並べ、付け外しした結果を、保存するまで送らないこと', async () => {
    const fetchMock = stubFetch({
      settings: [setting('料理'), setting('手芸')],
      fields: [managedFields('手芸', '料理')],
    })
    render(<EditionFieldSettingPanel />)

    expect(await findNames()).toEqual(['手芸', '料理'])
    expect(chip('手芸')).toHaveAttribute('aria-pressed', 'false')
    expect(chip('料理')).toHaveAttribute('aria-pressed', 'true')

    await toggle('手芸')
    await toggle('料理')
    expect(chip('手芸')).toHaveAttribute('aria-pressed', 'true')
    expect(chip('料理')).toHaveAttribute('aria-pressed', 'false')
    expect(screen.getByRole('status')).toHaveTextContent('変更はまだ保存していません')
    expect(savedBodies(fetchMock)).toEqual([])

    await save()
    expect(await screen.findByText('保存しました。次に組む紙面から使います')).toBeInTheDocument()
    expect(savedBodies(fetchMock)).toEqual([[SETTING_PATH, '{"names":["手芸"]}']])
  })

  it('表記だけが違う名前は、記事のタグと同じ1つとして並べること', async () => {
    stubFetch({ settings: [setting('ai')], fields: [managedFields('ＡＩ')] })
    render(<EditionFieldSettingPanel />)

    expect(await findNames()).toEqual(['ＡＩ'])
    expect(chip('ＡＩ')).toHaveAttribute('aria-pressed', 'true')
    await toggle('ＡＩ')
    expect(chip('ＡＩ')).toHaveAttribute('aria-pressed', 'false')
  })

  it('最近の記事にないタグは並べ、除外したタグは、指定していなければ並べないこと', async () => {
    stubFetch({
      settings: [setting()],
      fields: [managedFields(field('園芸', { active: false }), field('占い', { excluded: true }))],
    })
    render(<EditionFieldSettingPanel />)

    expect(await findNames()).toEqual(['園芸'])
  })

  it('記事のタグにない指定も並べ、外して保存すると一覧から消えること', async () => {
    const fetchMock = stubFetch({
      settings: [setting('占い', '手芸'), setting()],
      fields: [managedFields('料理', field('占い', { excluded: true }))],
    })
    render(<EditionFieldSettingPanel />)

    expect(await findNames()).toEqual(['料理', '占い', '手芸'])
    expect(chip('占い')).toHaveAttribute('aria-pressed', 'true')
    await toggle('占い')
    await toggle('手芸')
    expect(await findNames()).toEqual(['料理', '占い', '手芸'])

    await save()
    expect(await screen.findByText(/保存しました/)).toBeInTheDocument()
    expect(await findNames()).toEqual(['料理'])
    expect(savedBodies(fetchMock)).toEqual([[SETTING_PATH, '{"names":[]}']])
  })

  it('10個に達したら、ほかのタグを選べず、外すとまた選べること', async () => {
    const names = Array.from({ length: 10 }, (_, index) => `タグ${index}`)
    stubFetch({ settings: [setting(...names)], fields: [managedFields(...names, '料理')] })
    render(<EditionFieldSettingPanel />)

    await findNames()
    expect(screen.getByText(/指定できるのは10個までです/)).toBeInTheDocument()
    expect(chip('料理')).toBeDisabled()
    expect(chip('タグ9')).toBeEnabled()

    await toggle('タグ9')
    await toggle('料理')
    expect(chip('料理')).toHaveAttribute('aria-pressed', 'true')
    expect(chip('タグ9')).toBeDisabled()
  })

  it('保存に失敗したら、理由を示し、選んだタグを残すこと', async () => {
    stubFetch({ settings: [setting(), failure('多すぎます')], fields: [managedFields('料理')] })
    render(<EditionFieldSettingPanel />)

    await findNames()
    await toggle('料理')
    await save()

    expect(await screen.findByRole('alert')).toHaveTextContent('保存できませんでした: 多すぎます')
    expect(chip('料理')).toHaveAttribute('aria-pressed', 'true')
    expect(screen.getByText('変更はまだ保存していません')).toBeInTheDocument()
  })

  it('保存している間に選んだタグを、保存の結果で消さないこと', async () => {
    let finish = (_: Response) => {}
    const saving = new Promise<Response>((resolve) => {
      finish = resolve
    })
    vi.stubGlobal(
      'fetch',
      vi.fn<typeof fetch>(async (path, init) => {
        if (path !== SETTING_PATH) return managedFields('手芸', '料理')
        return init?.method === 'PUT' ? saving : setting('料理')
      }),
    )
    render(<EditionFieldSettingPanel />)

    await findNames()
    await save()
    await toggle('手芸')
    finish(setting('料理'))

    expect(await screen.findByRole('button', { name: '保存する' })).toBeInTheDocument()
    expect(chip('手芸')).toHaveAttribute('aria-pressed', 'true')
    expect(screen.getByText('変更はまだ保存していません')).toBeInTheDocument()
  })

  it('タグが1つもなければ、そのことと、追加できる画面を示すこと', async () => {
    stubFetch({ settings: [setting()] })
    render(<EditionFieldSettingPanel />)

    expect(await screen.findByText('記事のタグは、まだありません')).toBeInTheDocument()
    expect(screen.getByRole('link', { name: '記事のタグ' })).toHaveAttribute(
      'href',
      '/article/field',
    )
  })

  it.each([
    {
      target: '指定',
      settings: [failure('失敗'), setting('料理')],
      fields: [managedFields('料理'), managedFields('料理')],
    },
    {
      target: '記事のタグ',
      settings: [setting('料理'), setting('料理')],
      fields: [failure('失敗'), managedFields('料理')],
    },
  ])('$targetの読み込みに失敗したら、一覧を出さず、もう一度読み込めること', async (responses) => {
    stubFetch(responses)
    render(<EditionFieldSettingPanel />)

    expect(await screen.findByRole('alert')).toHaveTextContent('重視するタグを読み込めません: 失敗')
    expect(screen.queryByRole('button', { name: '保存する' })).not.toBeInTheDocument()
    await userEvent.click(screen.getByRole('button', { name: 'もう一度読み込む' }))

    expect(await findNames()).toEqual(['料理'])
    expect(chip('料理')).toHaveAttribute('aria-pressed', 'true')
    expect(screen.queryByRole('alert')).not.toBeInTheDocument()
  })
})
