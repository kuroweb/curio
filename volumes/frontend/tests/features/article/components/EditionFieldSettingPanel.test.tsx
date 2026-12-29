import { screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'

import { EditionFieldSettingPanel } from '@/features/article/components/EditionFieldSettingPanel'
import { render } from '@/tests/render'

const PATH = '/api/v1/article/edition_field_setting'

function stubFetch(...responses: Response[]) {
  const fetchMock = vi.fn<typeof fetch>(async () => responses.shift() ?? Response.error())
  vi.stubGlobal('fetch', fetchMock)
  return fetchMock
}

function setting(fields: string | null, defaultFields: string | null = null) {
  return Response.json({ fields, default_fields: defaultFields })
}

function failure(message: string) {
  return Response.json({ error: { code: 400, message, details: [] } }, { status: 400 })
}

function findField() {
  return screen.findByRole('textbox', { name: '分野' })
}

function save() {
  return userEvent.click(screen.getByRole('button', { name: '保存する' }))
}

describe('EditionFieldSettingPanel', () => {
  it('画面で指定した分野を変えて保存し、整えた値と、いつから使うかを示すこと', async () => {
    const fetchMock = stubFetch(setting('料理'), setting('料理、手芸'))
    render(<EditionFieldSettingPanel />)

    const field = await findField()
    expect(field).toHaveValue('料理')
    expect(screen.queryByText(/の指定: /)).not.toBeInTheDocument()
    await userEvent.type(field, '、手芸 ')
    await save()

    expect(await screen.findByText('保存しました。次に組む紙面から使います')).toBeInTheDocument()
    expect(field).toHaveValue('料理、手芸')
    expect(fetchMock.mock.calls[1]).toEqual([
      PATH,
      expect.objectContaining({ method: 'PUT', body: '{"fields":"料理、手芸 "}' }),
    ])

    await userEvent.type(field, '、')
    expect(screen.queryByText(/保存しました/)).not.toBeInTheDocument()
  })

  it('環境変数の指定があれば、画面の指定とは別に示し、空にして保存できること', async () => {
    const fetchMock = stubFetch(setting('料理', '園芸'), setting(null, '園芸'))
    render(<EditionFieldSettingPanel />)

    const field = await findField()
    expect(screen.getByText('環境変数 EDITION_FIELDS の指定: 園芸')).toBeInTheDocument()
    await userEvent.clear(field)
    await save()

    expect(await screen.findByText(/保存しました/)).toBeInTheDocument()
    expect(field).toHaveValue('')
    expect(fetchMock.mock.calls[1][1]?.body).toBe('{"fields":""}')
  })

  it('保存に失敗したら、理由を示し、入力を残すこと', async () => {
    stubFetch(setting(null), failure('長すぎます'))
    render(<EditionFieldSettingPanel />)

    const field = await findField()
    await userEvent.type(field, '料理')
    await save()

    expect(await screen.findByRole('alert')).toHaveTextContent('保存できませんでした: 長すぎます')
    expect(field).toHaveValue('料理')
    expect(screen.queryByText(/保存しました/)).not.toBeInTheDocument()
  })

  it('読み込みに失敗したら、入力の欄を出さず、もう一度読み込めること', async () => {
    stubFetch(failure('失敗'), setting('料理'))
    render(<EditionFieldSettingPanel />)

    expect(await screen.findByRole('alert')).toHaveTextContent('重視する分野を読み込めません: 失敗')
    expect(screen.queryByRole('textbox')).not.toBeInTheDocument()
    await userEvent.click(screen.getByRole('button', { name: 'もう一度読み込む' }))

    expect(await findField()).toHaveValue('料理')
    expect(screen.queryByRole('alert')).not.toBeInTheDocument()
  })
})
