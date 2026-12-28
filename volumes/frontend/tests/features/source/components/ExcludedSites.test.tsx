import { screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it, vi } from 'vitest'

import { ExcludedSites } from '@/features/source/components/ExcludedSites'
import { render } from '@/tests/render'
import type { components } from '@/types/api-schema'

type Schemas = components['schemas']

interface Api {
  excluded?: string[]
  unreadable?: Schemas['Source.UnreadableSite'][]
  preview?: Partial<Schemas['Source.ExcludedSiteDeletionPreview']>
  failures?: Record<string, string>
}

const PATH = '/api/v1/source/excluded_sites'

function stubApi({ excluded = [], unreadable = [], preview, failures = {} }: Api = {}) {
  let domains = excluded
  const fetchMock = vi.fn<typeof fetch>(async (input, init) => {
    const path = String(input)
    const operation = init?.method ?? (path.includes('/deletion_preview') ? 'PREVIEW' : 'GET')
    if (failures[operation]) {
      const error = { code: 400, message: failures[operation], details: [] }
      return Response.json({ error }, { status: 400 })
    }
    if (operation === 'PREVIEW') {
      return Response.json({
        domain: 'nytimes.com',
        deleted_article_count: 2,
        deleted_saved_article_count: 0,
        ...preview,
      })
    }
    if (operation === 'POST') {
      const { domain } = JSON.parse(String(init?.body)) as { domain: string }
      domains = [...domains, domain]
      return Response.json({ id: domains.length, domain }, { status: 201 })
    }
    if (operation === 'DELETE') {
      domains = domains.filter((_, index) => path !== `${PATH}/${index + 1}`)
      return new Response(null, { status: 204 })
    }
    if (path === PATH) {
      return Response.json({
        excluded_sites: domains.map((domain, index) => ({ id: index + 1, domain })),
      })
    }
    return Response.json({
      unreadable_sites: unreadable.filter(({ domain }) => !domains.includes(domain)),
    })
  })
  vi.stubGlobal('fetch', fetchMock)
  return (method: string) =>
    fetchMock.mock.calls
      .filter(([, init]) => init?.method === method)
      .map(([path, init]) => [path, init?.body])
}

async function submit(value: string) {
  const input = await screen.findByRole('textbox', { name: '除外するサイトのドメインか URL' })
  await userEvent.type(input, value)
  await userEvent.click(screen.getByRole('button', { name: '除外する' }))
}

function findDialog() {
  return screen.findByRole('dialog', { name: 'nytimes.com の記事を除外しますか？' })
}

describe('ExcludedSites', () => {
  it('消える記事の件数を示し、確かめてから除外すること', async () => {
    const requests = stubApi({ preview: { deleted_saved_article_count: 1 } })
    render(<ExcludedSites />)

    await submit('https://www.nytimes.com/')

    const dialog = within(await findDialog())
    expect(dialog.getByText('2件')).toBeInTheDocument()
    expect(dialog.getByText('1件')).toBeInTheDocument()
    expect(requests('POST')).toEqual([])
    await userEvent.click(dialog.getByRole('button', { name: '除外する' }))

    const result = await screen.findByRole('status')
    expect(result).toHaveTextContent('nytimes.com を除外しました')
    expect(result).toHaveFocus()
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
    expect(screen.getByRole('button', { name: 'nytimes.comの除外を外す' })).toBeInTheDocument()
    expect(screen.getByRole('textbox')).toHaveValue('')
    expect(requests('POST')).toEqual([[PATH, '{"domain":"nytimes.com"}']])
  })

  it('取っておいた記事が消えないときは、その件数を出さないこと', async () => {
    stubApi()
    render(<ExcludedSites />)

    await submit('nytimes.com')

    expect(within(await findDialog()).queryByText(/「あとで読む」/)).not.toBeInTheDocument()
  })

  it('消える記事がなければ、そのことを示すこと', async () => {
    stubApi({ preview: { deleted_article_count: 0 } })
    render(<ExcludedSites />)

    await submit('nytimes.com')

    expect(within(await findDialog()).getByText('消える記事はありません。')).toBeInTheDocument()
  })

  it('キャンセルしたら、入力を残し、除外せずに閉じること', async () => {
    const requests = stubApi()
    render(<ExcludedSites />)

    await submit('nytimes.com')
    await userEvent.click(within(await findDialog()).getByRole('button', { name: 'キャンセル' }))

    await waitFor(() => expect(screen.queryByRole('dialog')).not.toBeInTheDocument())
    expect(screen.getByRole('textbox')).toHaveValue('nytimes.com')
    expect(requests('POST')).toEqual([])
  })

  it('空のまま送ったら、送らずに誤りを示すこと', async () => {
    stubApi()
    render(<ExcludedSites />)

    await userEvent.click(await screen.findByRole('button', { name: '除外する' }))

    expect(screen.getByText('ドメインか URL を入力してください')).toBeInTheDocument()
    expect(screen.getByRole('textbox')).toHaveFocus()
  })

  it('ドメインを断られたら、理由を項目の下に示すこと', async () => {
    stubApi({ failures: { PREVIEW: 'ドメインの形が正しくありません' } })
    render(<ExcludedSites />)

    await submit('com')

    await waitFor(() =>
      expect(screen.getByRole('textbox')).toHaveAccessibleDescription(
        'ドメインの形が正しくありません',
      ),
    )
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
  })

  it('除外に失敗したら、確認の中に理由を示すこと', async () => {
    stubApi({ failures: { POST: 'すでに登録されています' } })
    render(<ExcludedSites />)

    await submit('nytimes.com')
    const dialog = within(await findDialog())
    await userEvent.click(dialog.getByRole('button', { name: '除外する' }))

    expect(await dialog.findByRole('alert')).toHaveTextContent(
      '除外できませんでした: すでに登録されています',
    )
  })

  it('読めなかったサイトを件数と一緒に示し、そこから除外できること', async () => {
    stubApi({ unreadable: [{ domain: 'nytimes.com', article_count: 3 }] })
    render(<ExcludedSites />)

    expect(await screen.findByText('3件')).toBeInTheDocument()
    await userEvent.click(screen.getByRole('button', { name: 'nytimes.comを除外する' }))
    await userEvent.click(within(await findDialog()).getByRole('button', { name: '除外する' }))

    expect(await screen.findByText('読めなかったサイトはありません')).toBeInTheDocument()
    expect(screen.getByRole('button', { name: 'nytimes.comの除外を外す' })).toBeInTheDocument()
  })

  it('読めなかったサイトが多ければ、先頭だけを示し、残りは押してから出すこと', async () => {
    stubApi({
      unreadable: Array.from({ length: 12 }, (_, index) => ({
        domain: `site${index}.example`,
        article_count: 1,
      })),
    })
    render(<ExcludedSites />)

    expect(await screen.findAllByRole('listitem')).toHaveLength(10)
    await userEvent.click(screen.getByRole('button', { name: '残りの2件も表示する' }))

    expect(screen.getAllByRole('listitem')).toHaveLength(12)
  })

  it('除外を外せること', async () => {
    const requests = stubApi({ excluded: ['nytimes.com'] })
    render(<ExcludedSites />)

    await userEvent.click(await screen.findByRole('button', { name: 'nytimes.comの除外を外す' }))

    expect(await screen.findByText('nytimes.com の除外を外しました')).toBeInTheDocument()
    expect(screen.getByText('除外しているサイトはありません')).toBeInTheDocument()
    expect(requests('DELETE')).toEqual([[`${PATH}/1`, undefined]])
  })

  it('除外を外せなければ、理由を示して一覧に残すこと', async () => {
    stubApi({ excluded: ['nytimes.com'], failures: { DELETE: '失敗' } })
    render(<ExcludedSites />)

    await userEvent.click(await screen.findByRole('button', { name: 'nytimes.comの除外を外す' }))

    expect(await screen.findByRole('alert')).toHaveTextContent('除外を外せませんでした: 失敗')
    expect(screen.getByRole('button', { name: 'nytimes.comの除外を外す' })).toBeInTheDocument()
  })

  it('読み込めなければ、0件と区別して示すこと', async () => {
    stubApi({ failures: { GET: '失敗' } })
    render(<ExcludedSites />)

    expect(await screen.findByRole('alert')).toHaveTextContent('除外するサイトを読み込めません')
    expect(screen.queryByText('除外しているサイトはありません')).not.toBeInTheDocument()
  })
})
