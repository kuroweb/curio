import { readFileSync } from 'node:fs'

import { describe, expect, it } from 'vitest'

import { KIND_LABELS, KINDS } from '@/features/article/lib/kind'

describe('KIND_LABELS', () => {
  it('キー、名前、並びが、API スキーマと一致すること', () => {
    const description = KINDS.map((kind) => `${kind} は${KIND_LABELS[kind]}`).join('、')

    expect(readFileSync('types/api-schema.ts', 'utf8')).toContain(`@description ${description}\n`)
  })
})
