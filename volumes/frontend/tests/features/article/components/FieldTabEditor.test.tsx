import { fireEvent, screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { afterEach, describe, expect, it, vi } from 'vitest'

import { FieldTabEditor } from '@/features/article/components/FieldTabEditor'
import { render } from '@/tests/render'

const NAMES = new Map([
  [1, '園芸'],
  [2, '手芸'],
  [3, '料理'],
  [4, '天文'],
])
const ROW_HEIGHT = 50

function field(id: number) {
  return { id, name: NAMES.get(id) ?? '' }
}

function stubApi(failures: Record<string, string> = {}) {
  const saved: unknown[] = []
  vi.stubGlobal(
    'fetch',
    vi.fn<typeof fetch>(async (_input, init) => {
      const method = init?.method ?? 'GET'
      if (failures[method]) {
        const error = { code: 400, message: failures[method], details: [] }
        return Response.json({ error }, { status: 400 })
      }
      if (method === 'PUT') {
        const { field_ids: ids } = JSON.parse(String(init?.body)) as { field_ids: number[] }
        saved.push(ids)
        return Response.json({ fields: ids.map(field) })
      }
      const fields = [...NAMES.keys()].map((id) => ({
        ...field(id),
        active: id !== 2,
        excluded: id === 4,
        article_count: 1,
      }))
      return Response.json({ fields })
    }),
  )
  return saved
}

function renderEditor(shown: number[]) {
  const onSave = vi.fn()
  const onClose = vi.fn()
  render(<FieldTabEditor opened fields={shown.map(field)} onSave={onSave} onClose={onClose} />)
  return { onSave, onClose }
}

async function rows(label: string) {
  const list = await screen.findByRole('list', { name: label })
  return within(list)
    .getAllByRole('listitem')
    .map((row) => row.textContent)
}

async function press(name: string) {
  await userEvent.click(await screen.findByRole('button', { name }))
}

function grip(name: string) {
  return screen.getByRole('button', { name: new RegExp(`^${name}を並び替える`) })
}

// jsdom は位置を計算しないので、一覧の高さを行の数から作る。
function stubRowHeight() {
  const list = screen.getByRole('list', { name: '出している分野' })
  vi.spyOn(list, 'getBoundingClientRect').mockImplementation(
    () => new DOMRect(0, 0, 300, list.children.length * ROW_HEIGHT),
  )
}

function dragStart(name: string, y: number) {
  stubRowHeight()
  const pointer = { pointerId: 1, pointerType: 'touch', clientX: 280 }
  fireEvent.pointerDown(grip(name), { ...pointer, clientY: 200 })
  fireEvent.pointerMove(document, { ...pointer, clientY: 200 + y })
  return { ...pointer, clientY: 200 + y }
}

describe('FieldTabEditor', () => {
  afterEach(() => {
    vi.restoreAllMocks()
    vi.unstubAllGlobals()
  })

  it('「すべて」に続けて、出している分野を順に並べ、出していない分野から、除外した分野を除くこと', async () => {
    stubApi()
    renderEditor([3])

    expect(await rows('出していない分野')).toEqual(['園芸', '手芸'])
    expect(await rows('出している分野')).toEqual(['すべていつも先頭', '料理'])
    expect(screen.queryByRole('button', { name: /^すべてを/ })).not.toBeInTheDocument()
  })

  it('外すと「出していない分野」へ、出すと「出している分野」の最後へ移り、保存するまで送らないこと', async () => {
    const saved = stubApi()
    const { onSave } = renderEditor([1, 3])

    await press('園芸を外す')
    expect(await rows('出していない分野')).toEqual(['園芸', '手芸'])
    await press('手芸を出す')
    expect(await rows('出している分野')).toEqual(['すべていつも先頭', '料理', '手芸'])
    expect(await rows('出していない分野')).toEqual(['園芸'])
    expect(saved).toEqual([])

    await press('保存する')
    await waitFor(() => expect(onSave).toHaveBeenCalledWith([field(3), field(2)]))
    expect(saved).toEqual([[3, 2]])
  })

  it('つまみを上下に動かすと、離した位置へ並び替わること', async () => {
    const saved = stubApi()
    renderEditor([1, 2, 3])

    const down = dragStart('園芸', ROW_HEIGHT * 1.6)
    fireEvent.pointerUp(document, down)
    expect(await rows('出している分野')).toEqual(['すべていつも先頭', '手芸', '料理', '園芸'])

    // 「すべて」より上まで動かしても、その次で止まる。
    const up = dragStart('料理', -ROW_HEIGHT * 5)
    fireEvent.pointerUp(document, up)
    expect(await rows('出している分野')).toEqual(['すべていつも先頭', '料理', '手芸', '園芸'])

    await press('保存する')
    await waitFor(() => expect(saved).toEqual([[3, 2, 1]]))
  })

  it('並び替えの途中で操作が打ち切られたら、元の順に戻すこと', async () => {
    stubApi()
    renderEditor([1, 2, 3])

    fireEvent.pointerCancel(document, dragStart('園芸', ROW_HEIGHT * 2))

    expect(await rows('出している分野')).toEqual(['すべていつも先頭', '園芸', '手芸', '料理'])
  })

  it('つまみは上下の矢印キーでも動かせ、両端では止まること', async () => {
    stubApi()
    renderEditor([1, 2, 3])

    grip('手芸').focus()
    await userEvent.keyboard('{ArrowUp}{ArrowUp}')
    expect(await rows('出している分野')).toEqual(['すべていつも先頭', '手芸', '園芸', '料理'])
    await userEvent.keyboard('{ArrowDown}{ArrowDown}{ArrowDown}')
    expect(await rows('出している分野')).toEqual(['すべていつも先頭', '園芸', '料理', '手芸'])
    expect(grip('手芸')).toHaveFocus()
  })

  it('すべて外すと、保存したときに何が出るかを示し、空で保存できること', async () => {
    const saved = stubApi()
    renderEditor([3])
    expect(screen.queryByText(/1つも出さずに保存すると/)).not.toBeInTheDocument()

    await press('料理を外す')
    expect(screen.getByText(/1つも出さずに保存すると/)).toBeInTheDocument()

    await press('保存する')
    await waitFor(() => expect(saved).toEqual([[]]))
  })

  it('変えていなければ、保存しても送らずに閉じること', async () => {
    const saved = stubApi()
    const { onSave, onClose } = renderEditor([1, 3])

    await press('料理を外す')
    await press('料理を出す')
    await press('保存する')

    expect(onClose).toHaveBeenCalledOnce()
    expect(onSave).not.toHaveBeenCalled()
    expect(saved).toEqual([])
  })

  it('保存できなければ、理由を示し、変えた内容を残すこと', async () => {
    stubApi({ PUT: '失敗' })
    const { onSave } = renderEditor([1, 3])

    await press('園芸を外す')
    await press('保存する')

    expect(await screen.findByRole('alert')).toHaveTextContent('保存できませんでした: 失敗')
    expect(await rows('出している分野')).toEqual(['すべていつも先頭', '料理'])
    expect(onSave).not.toHaveBeenCalled()
  })

  it('分野を読み込めなければ、0件と区別して示すこと', async () => {
    stubApi({ GET: '失敗' })
    renderEditor([1])

    expect(await screen.findByRole('alert')).toHaveTextContent('分野を読み込めません: 失敗')
    expect(screen.queryByText('出していない分野はありません')).not.toBeInTheDocument()
  })
})
