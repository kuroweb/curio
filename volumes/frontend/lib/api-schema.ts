import type { components } from '@/types/api-schema'

import type { CamelCaseKeys } from 'camelcase-keys'

type CamelCaseObject<T> = T extends Record<string, unknown> ? CamelCaseKeys<T, true> : T

// lib/http-client が応答のキーを camelCase に変えるため、OpenAPI の型も camelCase にする
export type ApiSchema<Name extends keyof components['schemas']> = CamelCaseObject<
  components['schemas'][Name]
>
