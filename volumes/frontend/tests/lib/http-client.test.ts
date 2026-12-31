import { describe, expect, it, vi } from 'vitest'

import { http } from '@/lib/http-client'

function stubFetch(body: string, status = 200) {
  const fetchMock = vi.fn<typeof fetch>(async () => new Response(body, { status }))
  vi.stubGlobal('fetch', fetchMock)
  return fetchMock
}

describe('http', () => {
  it('同じホストのパスを、キャッシュを使わずに呼ぶこと', async () => {
    const fetchMock = stubFetch('{}')

    await http('/api/v1/articles')

    expect(fetchMock).toHaveBeenCalledWith('/api/v1/articles', {
      cache: 'no-store',
      signal: undefined,
    })
  })

  it('要求の本文のキーを snake_case に変えて送ること', async () => {
    const fetchMock = stubFetch('{}')

    await http('/api/v1/articles', {
      method: 'POST',
      body: { fetchIntervalMinutes: null, tabs: [{ fieldIds: [1], name: 'a' }] },
    })

    expect(fetchMock).toHaveBeenCalledWith('/api/v1/articles', {
      cache: 'no-store',
      signal: undefined,
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: '{"fetch_interval_minutes":null,"tabs":[{"field_ids":[1],"name":"a"}]}',
    })
  })

  it('クエリパラメータのキーを snake_case に変え、値のないものを除いて送ること', async () => {
    const fetchMock = stubFetch('{}')

    await http('/api/v1/articles', {
      query: { sourceId: 1, unread: false, cursor: undefined, name: 'a b' },
    })

    expect(fetchMock.mock.lastCall?.[0]).toBe('/api/v1/articles?source_id=1&unread=false&name=a+b')
  })

  it('本文のない 204 を、成功として返すこと', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn(async () => new Response(null, { status: 204 })),
    )

    expect(await http('/api/v1/articles/1', { method: 'DELETE' })).toEqual({
      data: null,
      error: null,
      status: 204,
    })
  })

  it('応答の中のオブジェクトと配列のキーを、再帰的に camelCase に変えること', async () => {
    stubFetch('[{"article_id":1,"source_items":[{"first_seen_at":"2026-01-01"}]}]')

    expect(await http('/api/v1/articles')).toEqual({
      data: [{ articleId: 1, sourceItems: [{ firstSeenAt: '2026-01-01' }] }],
      error: null,
      status: 200,
    })
  })

  it('エラーの本文の code・message・details を返すこと', async () => {
    stubFetch('{"error":{"code":400,"message":"URL が不正です","details":[]}}', 400)

    expect(await http('/api/v1/articles')).toEqual({
      data: null,
      error: { code: 400, message: 'URL が不正です', details: [] },
      status: 400,
    })
  })

  it('JSON でないエラーは、ステータスを code にすること', async () => {
    stubFetch('Bad Gateway', 502)

    expect(await http('/api/v1/articles')).toEqual({
      data: null,
      error: { code: 502, message: 'サーバーから正しい応答がありません', details: [] },
      status: 502,
    })
  })

  it('dataStatuses のステータスは、本文をデータとして返すこと', async () => {
    stubFetch('{"worker_state":"stopped"}', 503)

    expect(await http('/api/v1/articles', { dataStatuses: [503] })).toEqual({
      data: { workerState: 'stopped' },
      error: null,
      status: 503,
    })
  })

  it.each([
    '{"error":{"code":503,"message":"Internal Server Error.","details":[]}}',
    'Bad Gateway',
  ])('dataStatuses のステータスでも、契約の本文でない %j はエラーにすること', async (body) => {
    stubFetch(body, 503)

    expect(await http('/api/v1/articles', { dataStatuses: [503] })).toMatchObject({
      data: null,
      error: { code: 503 },
    })
  })

  it('通信に失敗したらエラーを返すこと', async () => {
    vi.stubGlobal('fetch', vi.fn().mockRejectedValue(new TypeError('Failed to fetch')))

    expect(await http('/api/v1/articles')).toEqual({
      data: null,
      error: { code: 500, message: 'サーバーに接続できません', details: [] },
      status: 500,
    })
  })
})
