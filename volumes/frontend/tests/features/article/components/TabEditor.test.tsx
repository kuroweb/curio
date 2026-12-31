import { fireEvent, screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { afterEach, describe, expect, it, vi } from 'vitest'

import type { Tab } from '@/features/article/api/types'
import { TabEditor } from '@/features/article/components/TabEditor'
import { render } from '@/tests/render'

const FIELDS = [
  { id: 1, name: '園芸' },
  { id: 2, name: '手芸' },
  { id: 3, name: '料理' },
  { id: 4, name: '占い' },
]
const SOURCES = [
  { id: 1, name: '暮らし通信' },
  { id: 2, name: '山の便り' },
]
const ROW_HEIGHT = 60

const LIFE: Tab = { id: 7, name: '暮らし', fields: [FIELDS[2]], sources: [SOURCES[0]] }
const CRAFT: Tab = { id: 8, name: '手しごと', fields: [FIELDS[1]], sources: [] }
const MOUNTAIN: Tab = { id: 9, name: '山', fields: [], sources: [SOURCES[1]] }

const LIFE_INPUT = { id: 7, name: '暮らし', field_ids: [3], source_ids: [1] }
const CRAFT_INPUT = { id: 8, name: '手しごと', field_ids: [2], source_ids: [] }

function stubApi(failures: Record<string, string> = {}) {
  const saved: unknown[] = []
  vi.stubGlobal(
    'fetch',
    vi.fn<typeof fetch>(async (input, init) => {
      const key = init?.method ?? String(input).split('/').at(-1)!
      if (failures[key]) {
        const error = { code: 400, message: failures[key], details: [] }
        return Response.json({ error }, { status: 400 })
      }
      if (key === 'PUT') {
        saved.push((JSON.parse(String(init?.body)) as { tabs: unknown }).tabs)
        return Response.json({ tabs: [CRAFT] })
      }
      if (key === 'sources') return Response.json({ sources: SOURCES })
      const fields = FIELDS.map((field) => ({
        ...field,
        active: field.id !== 2,
        excluded: field.id === 4,
        article_count: 1,
      }))
      return Response.json({ fields })
    }),
  )
  return saved
}

function renderEditor(...tabs: Tab[]) {
  const onSave = vi.fn()
  const onClose = vi.fn()
  render(<TabEditor opened tabs={tabs} onSave={onSave} onClose={onClose} />)
  return { onSave, onClose }
}

function rows() {
  return within(screen.getByRole('list', { name: 'タブ' }))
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
  const list = screen.getByRole('list', { name: 'タブ' })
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

const ALL_ROW = 'すべていつも先頭'
const LIFE_ROW = '暮らし#料理 暮らし通信'
const CRAFT_ROW = '手しごと#手芸'
const MOUNTAIN_ROW = '山山の便り'

describe('TabEditor', () => {
  afterEach(() => {
    vi.restoreAllMocks()
    vi.unstubAllGlobals()
  })

  describe('タブの一覧', () => {
    it('「すべて」に続けて、タブの名前と中身を順に並べること', () => {
      stubApi()
      renderEditor(LIFE, MOUNTAIN, { id: 10, name: '空', fields: [], sources: [] })

      expect(rows()).toEqual([ALL_ROW, LIFE_ROW, MOUNTAIN_ROW, '空中身はありません'])
      expect(screen.queryByRole('button', { name: /^すべてを/ })).not.toBeInTheDocument()
    })

    it('タブを消し、保存するまで送らないこと', async () => {
      const saved = stubApi()
      const { onSave } = renderEditor(LIFE, CRAFT)

      await press('暮らしを消す')
      expect(rows()).toEqual([ALL_ROW, CRAFT_ROW])
      expect(saved).toEqual([])

      await press('保存する')
      await waitFor(() => expect(onSave).toHaveBeenCalledWith([CRAFT]))
      expect(saved).toEqual([[CRAFT_INPUT]])
    })

    it('つまみを上下に動かすと、離した位置へ並び替わること', async () => {
      const saved = stubApi()
      renderEditor(CRAFT, MOUNTAIN, LIFE)

      const down = dragStart('手しごと', ROW_HEIGHT * 1.6)
      fireEvent.pointerUp(document, down)
      expect(rows()).toEqual([ALL_ROW, MOUNTAIN_ROW, LIFE_ROW, CRAFT_ROW])

      // 「すべて」より上まで動かしても、その次で止まる。
      const up = dragStart('暮らし', -ROW_HEIGHT * 5)
      fireEvent.pointerUp(document, up)
      expect(rows()).toEqual([ALL_ROW, LIFE_ROW, MOUNTAIN_ROW, CRAFT_ROW])

      await press('保存する')
      await waitFor(() =>
        expect(saved).toEqual([
          [LIFE_INPUT, expect.objectContaining({ id: 9 }), expect.objectContaining({ id: 8 })],
        ]),
      )
    })

    it('並び替えの途中で操作が打ち切られたら、元の順に戻すこと', () => {
      stubApi()
      renderEditor(LIFE, CRAFT)

      fireEvent.pointerCancel(document, dragStart('暮らし', ROW_HEIGHT))

      expect(rows()).toEqual([ALL_ROW, LIFE_ROW, CRAFT_ROW])
    })

    it('つまみは上下の矢印キーでも動かせ、両端では止まること', async () => {
      stubApi()
      renderEditor(LIFE, CRAFT, MOUNTAIN)

      grip('手しごと').focus()
      await userEvent.keyboard('{ArrowUp}{ArrowUp}')
      expect(rows()).toEqual([ALL_ROW, CRAFT_ROW, LIFE_ROW, MOUNTAIN_ROW])
      await userEvent.keyboard('{ArrowDown}{ArrowDown}{ArrowDown}')
      expect(rows()).toEqual([ALL_ROW, LIFE_ROW, MOUNTAIN_ROW, CRAFT_ROW])
      expect(grip('手しごと')).toHaveFocus()
    })

    it('保存できなければ、理由を示し、変えた内容を残すこと', async () => {
      stubApi({ PUT: '失敗' })
      const { onSave } = renderEditor(LIFE, CRAFT)

      await press('暮らしを消す')
      await press('保存する')

      expect(await screen.findByRole('alert')).toHaveTextContent('保存できませんでした: 失敗')
      expect(rows()).toEqual([ALL_ROW, CRAFT_ROW])
      expect(onSave).not.toHaveBeenCalled()
    })
  })

  describe('タブの中身', () => {
    it('選んであるタグと情報源に印を付け、除外したタグを出さないこと', async () => {
      stubApi()
      renderEditor(LIFE)

      await press('暮らしの中身を変える')

      expect(screen.getByRole('dialog', { name: 'タブの中身' })).toBeInTheDocument()
      expect(screen.getByLabelText('名前')).toHaveValue('暮らし')
      const pressed = async (group: string) =>
        within(await screen.findByRole('group', { name: group }))
          .getAllByRole('button')
          .map((button) => [button.textContent, button.getAttribute('aria-pressed')])
      expect(await pressed('タグ')).toEqual([
        ['＋園芸', 'false'],
        ['＋手芸', 'false'],
        ['料理', 'true'],
      ])
      expect(await pressed('情報源')).toEqual([
        ['暮らし通信', 'true'],
        ['＋山の便り', 'false'],
      ])
    })

    it('名前、タグ、情報源を変えて保存すると、一覧でした変更と一緒に送ること', async () => {
      const saved = stubApi()
      const { onSave } = renderEditor(CRAFT, MOUNTAIN, LIFE)

      await press('山を消す')
      await press('暮らしの中身を変える')
      await userEvent.clear(screen.getByLabelText('名前'))
      await userEvent.type(screen.getByLabelText('名前'), '家')
      await press('園芸')
      await press('料理')
      await press('山の便り')
      await press('保存する')

      await waitFor(() => expect(onSave).toHaveBeenCalled())
      expect(saved).toEqual([
        [CRAFT_INPUT, { id: 7, name: '家', field_ids: [1], source_ids: [1, 2] }],
      ])
    })

    it('タブを追加すると、最後に加えて送ること', async () => {
      const saved = stubApi()
      renderEditor(LIFE)

      await press('タブを追加する')
      await userEvent.type(screen.getByLabelText('名前'), '庭')
      await press('園芸')
      await press('保存する')

      await waitFor(() =>
        expect(saved).toEqual([
          [LIFE_INPUT, { id: null, name: '庭', field_ids: [1], source_ids: [] }],
        ]),
      )
    })

    it('名前がなければ、送らずに誤りを示し、名前の欄へ移ること', async () => {
      const saved = stubApi()
      renderEditor()

      await press('タブを追加する')
      await press('保存する')

      expect(screen.getByText('タブの名前を入力してください')).toBeInTheDocument()
      expect(screen.getByLabelText('名前')).toHaveFocus()
      expect(saved).toEqual([])
    })

    it('名前の欄で Enter を押しても、保存しないこと', async () => {
      const saved = stubApi()
      renderEditor()

      await press('タブを追加する')
      await userEvent.type(screen.getByLabelText('名前'), '庭{Enter}')

      expect(screen.getByLabelText('名前')).toHaveValue('庭')
      expect(saved).toEqual([])
    })

    it('戻ると、このタブへの変更だけを捨てて、一覧を出すこと', async () => {
      const saved = stubApi()
      renderEditor(LIFE, CRAFT)

      await press('手しごとを消す')
      await press('暮らしの中身を変える')
      await press('園芸')
      await press('戻る')

      expect(screen.getByRole('dialog', { name: 'タブの編集' })).toBeInTheDocument()
      expect(rows()).toEqual([ALL_ROW, LIFE_ROW])
      await press('保存する')
      await waitFor(() => expect(saved).toEqual([[LIFE_INPUT]]))
    })

    it('保存できなければ、理由を示し、入力を残すこと', async () => {
      stubApi({ PUT: '失敗' })
      const { onSave } = renderEditor(LIFE)

      await press('暮らしの中身を変える')
      await press('園芸')
      await press('保存する')

      expect(await screen.findByRole('alert')).toHaveTextContent('保存できませんでした: 失敗')
      expect(screen.getByRole('button', { name: '園芸', pressed: true })).toBeInTheDocument()
      expect(onSave).not.toHaveBeenCalled()
    })

    it('タグを読み込めなければ、0件と区別して示し、情報源は選べること', async () => {
      stubApi({ managed_fields: '失敗' })
      renderEditor(LIFE)

      await press('暮らしの中身を変える')

      expect(await screen.findByRole('alert')).toHaveTextContent('タグを読み込めません: 失敗')
      expect(screen.queryByText('タグはまだありません')).not.toBeInTheDocument()
      expect(await screen.findByRole('button', { name: '山の便り' })).toBeInTheDocument()
    })
  })
})
