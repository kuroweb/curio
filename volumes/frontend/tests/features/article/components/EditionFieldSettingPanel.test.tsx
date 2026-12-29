import { screen, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'

import { EditionFieldSettingPanel } from '@/features/article/components/EditionFieldSettingPanel'
import { render } from '@/tests/render'

const SETTING_PATH = '/api/v1/article/edition_field_setting'

interface Responses {
  settings: Response[]
  candidates?: Response[]
}

function stubFetch({ settings, candidates = [fields()] }: Responses) {
  const fetchMock = vi.fn<typeof fetch>(async (path) => {
    const responses = path === SETTING_PATH ? settings : candidates
    return responses.shift() ?? Response.error()
  })
  vi.stubGlobal('fetch', fetchMock)
  return fetchMock
}

function setting(...names: string[]) {
  return Response.json({ names })
}

function fields(...names: string[]) {
  return Response.json({ fields: names.map((name, index) => ({ id: index + 1, name })) })
}

function failure(message: string) {
  return Response.json({ error: { code: 400, message, details: [] } }, { status: 400 })
}

function findInput() {
  return screen.findByRole('textbox', { name: '分野の名前' })
}

function namesGroup() {
  return screen.getByRole('group', { name: '指定した分野' })
}

function shownNames() {
  return within(namesGroup())
    .queryAllByRole('listitem')
    .map((item) => item.textContent)
}

function candidate(name: string) {
  return screen.getByRole('button', { name })
}

function click(name: string) {
  return userEvent.click(screen.getByRole('button', { name }))
}

function savedBodies(fetchMock: ReturnType<typeof stubFetch>) {
  return fetchMock.mock.calls
    .filter(([, init]) => init?.method === 'PUT')
    .map(([path, init]) => [path, init?.body])
}

describe('EditionFieldSettingPanel', () => {
  it('候補を押すと、その表記のまま足し、足した候補を見分けられ、もう一度押すと外すこと', async () => {
    stubFetch({ settings: [setting('ai')], candidates: [fields('ＡＩ', 'Web 開発')] })
    render(<EditionFieldSettingPanel />)

    await screen.findByRole('button', { name: 'ＡＩ' })
    expect(candidate('ＡＩ')).toHaveAttribute('aria-pressed', 'true')
    expect(candidate('Web 開発')).toHaveAttribute('aria-pressed', 'false')

    await userEvent.click(candidate('Web 開発'))
    expect(shownNames()).toEqual(['ai', 'Web 開発'])
    expect(candidate('Web 開発')).toHaveAttribute('aria-pressed', 'true')

    await userEvent.click(candidate('ＡＩ'))
    expect(shownNames()).toEqual(['Web 開発'])
  })

  it('候補がなくても、名前を書いて足し、保存できること', async () => {
    const fetchMock = stubFetch({ settings: [setting(), setting('料理', '手芸')] })
    render(<EditionFieldSettingPanel />)

    const input = await findInput()
    expect(await screen.findByText('分野の付いた記事は、まだありません')).toBeInTheDocument()
    expect(screen.getByText('まだ指定していません')).toBeInTheDocument()
    await userEvent.type(input, ' 料理 {Enter}')
    expect(input).toHaveValue('')
    expect(input).toHaveFocus()
    await userEvent.type(input, '手芸')
    await click('足す')

    expect(shownNames()).toEqual(['料理', '手芸'])
    expect(savedBodies(fetchMock)).toEqual([])
    expect(screen.getByRole('status')).toHaveTextContent('変更はまだ保存していません')

    await click('保存する')
    expect(await screen.findByText('保存しました。次に組む紙面から使います')).toBeInTheDocument()
    expect(savedBodies(fetchMock)).toEqual([[SETTING_PATH, '{"names":["料理","手芸"]}']])
  })

  it('区切って書いた名前を分け、表記だけが違う名前は足さないこと', async () => {
    stubFetch({ settings: [setting('AI')] })
    render(<EditionFieldSettingPanel />)

    await userEvent.type(await findInput(), '料理、ａｉ, Web  開発，web開発{Enter}')

    expect(shownNames()).toEqual(['AI', '料理', 'Web 開発'])
  })

  it('外すと、キーボードの位置を一覧に残し、すべて外して保存できること', async () => {
    const fetchMock = stubFetch({ settings: [setting('料理'), setting()] })
    render(<EditionFieldSettingPanel />)

    await findInput()
    await click('料理 を外す')
    expect(shownNames()).toEqual([])
    expect(namesGroup()).toHaveFocus()
    await click('保存する')

    expect(await screen.findByText(/保存しました/)).toBeInTheDocument()
    expect(savedBodies(fetchMock)).toEqual([[SETTING_PATH, '{"names":[]}']])
  })

  it('足さずに書いたままの名前も、保存するときに足すこと', async () => {
    const fetchMock = stubFetch({ settings: [setting('料理'), setting('料理', '手芸')] })
    render(<EditionFieldSettingPanel />)

    await userEvent.type(await findInput(), '手芸')
    await click('保存する')

    expect(await screen.findByText(/保存しました/)).toBeInTheDocument()
    expect(shownNames()).toEqual(['料理', '手芸'])
    expect(savedBodies(fetchMock)).toEqual([[SETTING_PATH, '{"names":["料理","手芸"]}']])
  })

  it('空か、20文字を超える名前は、理由を示して足さず、保存もしないこと', async () => {
    const fetchMock = stubFetch({ settings: [setting()] })
    render(<EditionFieldSettingPanel />)

    const input = await findInput()
    await click('足す')
    expect(input).toHaveAccessibleDescription(/分野の名前を入力してください/)

    await userEvent.type(input, 'あ'.repeat(21))
    await click('保存する')
    expect(input).toHaveAccessibleDescription(/1つ20文字以内で入力してください/)
    expect(input).toHaveValue('あ'.repeat(21))
    expect(input).toHaveFocus()
    expect(savedBodies(fetchMock)).toEqual([])

    await userEvent.type(input, '{Backspace}{Enter}')
    expect(shownNames()).toEqual(['あ'.repeat(20)])
  })

  it('10個に達したら、候補からも入力からも足せず、外すとまた足せること', async () => {
    const names = Array.from({ length: 10 }, (_, index) => `分野${index}`)
    stubFetch({ settings: [setting(...names)], candidates: [fields('分野0', '料理')] })
    render(<EditionFieldSettingPanel />)

    const input = await findInput()
    await screen.findByRole('button', { name: '料理' })
    expect(candidate('料理')).toBeDisabled()
    expect(candidate('分野0')).toBeEnabled()
    await userEvent.type(input, '手芸{Enter}')
    expect(input).toHaveAccessibleDescription(/指定できるのは10個までです/)
    expect(shownNames()).toEqual(names)

    await click('分野9 を外す')
    await userEvent.click(candidate('料理'))
    expect(shownNames()).toEqual([...names.slice(0, 9), '料理'])
  })

  it('保存に失敗したら、理由を示し、足した名前を残すこと', async () => {
    stubFetch({ settings: [setting(), failure('多すぎます')] })
    render(<EditionFieldSettingPanel />)

    await userEvent.type(await findInput(), '料理{Enter}')
    await click('保存する')

    expect(await screen.findByRole('alert')).toHaveTextContent('保存できませんでした: 多すぎます')
    expect(shownNames()).toEqual(['料理'])
    expect(screen.getByText('変更はまだ保存していません')).toBeInTheDocument()
  })

  it('保存している間に足した名前を、保存の結果で消さないこと', async () => {
    let finish = (_: Response) => {}
    const saving = new Promise<Response>((resolve) => {
      finish = resolve
    })
    vi.stubGlobal(
      'fetch',
      vi.fn<typeof fetch>(async (path, init) => {
        if (path !== SETTING_PATH) return fields()
        return init?.method === 'PUT' ? saving : setting('料理')
      }),
    )
    render(<EditionFieldSettingPanel />)

    const input = await findInput()
    await click('保存する')
    await userEvent.type(input, '手芸{Enter}')
    finish(setting('料理'))

    expect(await screen.findByRole('button', { name: '保存する' })).toBeInTheDocument()
    expect(shownNames()).toEqual(['料理', '手芸'])
    expect(screen.getByText('変更はまだ保存していません')).toBeInTheDocument()
  })

  it('候補を読み込めなくても、名前を書いて足せること', async () => {
    stubFetch({ settings: [setting()], candidates: [failure('失敗'), fields('AI')] })
    render(<EditionFieldSettingPanel />)

    expect(await screen.findByRole('alert')).toHaveTextContent(
      '最近の記事の分野を読み込めません: 失敗',
    )
    await userEvent.type(await findInput(), '料理{Enter}')
    expect(shownNames()).toEqual(['料理'])

    await click('もう一度読み込む')
    expect(await screen.findByRole('button', { name: 'AI' })).toBeInTheDocument()
  })

  it('指定の読み込みに失敗したら、入力の欄を出さず、もう一度読み込めること', async () => {
    stubFetch({ settings: [failure('失敗'), setting('料理')] })
    render(<EditionFieldSettingPanel />)

    expect(await screen.findByRole('alert')).toHaveTextContent('重視する分野を読み込めません: 失敗')
    expect(screen.queryByRole('textbox')).not.toBeInTheDocument()
    await click('もう一度読み込む')

    await findInput()
    expect(shownNames()).toEqual(['料理'])
    expect(screen.queryByRole('alert')).not.toBeInTheDocument()
  })
})
