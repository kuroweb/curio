import camelcaseKeys from 'camelcase-keys'

export interface ErrorData {
  code: number
  message: string
  details: unknown[]
}

export type ApiResponse<T> =
  { data: T; error: null; status: number } | { data: null; error: ErrorData; status: number }

export interface HttpRequestConfig {
  method?: 'GET' | 'POST' | 'PUT' | 'PATCH' | 'DELETE'
  query?: Record<string, string | number | boolean | null | undefined>
  body?: Record<string, unknown>
  signal?: AbortSignal
  keepalive?: boolean
  dataStatuses?: number[]
}

export async function http<T>(
  path: string,
  {
    method,
    query,
    body: requestBody,
    signal,
    keepalive,
    dataStatuses = [],
  }: HttpRequestConfig = {},
): Promise<ApiResponse<T>> {
  try {
    const response = await fetch(withQuery(path, query), {
      cache: 'no-store',
      signal,
      ...(method && { method }),
      ...(keepalive && { keepalive }),
      ...(requestBody && {
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(snakecaseKeys(requestBody)),
      }),
    })
    const body = parseBody(await response.text())
    const { status } = response

    // 想定外の例外も 503 で返るため、データとして扱うステータスでも共通のエラーの本文を見分ける
    if (response.ok || (dataStatuses.includes(status) && isObject(body) && !('error' in body))) {
      return { data: camelcase(body) as T, error: null, status }
    }
    return { data: null, error: toErrorData(status, body), status }
  } catch {
    const message = 'サーバーに接続できません'
    return { data: null, error: { code: 500, message, details: [] }, status: 500 }
  }
}

function withQuery(path: string, query: HttpRequestConfig['query'] = {}): string {
  const entries = Object.entries(snakecaseKeys(query)).filter(([, value]) => value != null)
  if (entries.length === 0) return path
  return `${path}?${new URLSearchParams(entries.map(([key, value]) => [key, String(value)]))}`
}

function parseBody(text: string): unknown {
  if (text.length === 0) return null

  try {
    return JSON.parse(text)
  } catch {
    return text
  }
}

function toErrorData(status: number, body: unknown): ErrorData {
  const error = isObject(body) && isObject(body.error) ? (camelcase(body.error) as ErrorData) : null

  return {
    code: error?.code ?? status,
    message: error?.message ?? 'サーバーから正しい応答がありません',
    details: error?.details ?? [],
  }
}

function camelcase(value: unknown): unknown {
  if (Array.isArray(value)) return value.map(camelcase)
  return isObject(value) ? camelcaseKeys(value, { deep: true }) : value
}

function snakecaseKeys(value: Record<string, unknown>): Record<string, unknown> {
  return Object.fromEntries(
    Object.entries(value).map(([key, item]) => [
      key.replace(/[A-Z]/g, (letter) => `_${letter.toLowerCase()}`),
      snakecase(item),
    ]),
  )
}

function snakecase(value: unknown): unknown {
  if (Array.isArray(value)) return value.map(snakecase)
  return isObject(value) ? snakecaseKeys(value) : value
}

function isObject(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value)
}
