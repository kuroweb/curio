import camelcaseKeys from 'camelcase-keys'

export interface ErrorData {
  code: number
  message: string
  details: unknown[]
}

export type ApiResponse<T> =
  { data: T; error: null; status: number } | { data: null; error: ErrorData; status: number }

export interface HttpRequestConfig {
  signal?: AbortSignal
  dataStatuses?: number[]
}

export async function http<T>(
  path: string,
  { signal, dataStatuses = [] }: HttpRequestConfig = {},
): Promise<ApiResponse<T>> {
  try {
    const response = await fetch(path, { cache: 'no-store', signal })
    const body = parseBody(await response.text())
    const { status } = response

    // 想定外の例外も 503 で返るため、データとして扱うステータスでも共通のエラーの本文を見分ける
    if (response.ok || (dataStatuses.includes(status) && isObject(body) && !('error' in body))) {
      return { data: camelcase(body) as T, error: null, status }
    }
    return { data: null, error: toErrorData(status, body), status }
  } catch (error) {
    const message = error instanceof Error ? error.message : 'Request failed.'
    return { data: null, error: { code: 500, message, details: [] }, status: 500 }
  }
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
    message: error?.message ?? 'Request failed.',
    details: error?.details ?? [],
  }
}

function camelcase(value: unknown): unknown {
  if (Array.isArray(value)) return value.map(camelcase)
  return isObject(value) ? camelcaseKeys(value, { deep: true }) : value
}

function isObject(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value)
}
