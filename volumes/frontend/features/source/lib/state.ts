import type { Source } from '../api/types'

export function isFailing({ enabled, lastError }: Source): boolean {
  return enabled && lastError !== null
}
