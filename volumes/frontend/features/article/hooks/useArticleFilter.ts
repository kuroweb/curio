import { parseAsBoolean, parseAsInteger, parseAsString, useQueryStates } from 'nuqs'

import { parseAsKind } from '../lib/kind'

export function useArticleFilter() {
  return useQueryStates(
    {
      query: parseAsString.withDefault(''),
      source: parseAsInteger,
      kind: parseAsKind,
      field: parseAsInteger,
      unread: parseAsBoolean.withDefault(false),
    },
    { history: 'push' },
  )
}
