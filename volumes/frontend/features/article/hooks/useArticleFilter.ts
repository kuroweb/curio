import { parseAsBoolean, parseAsInteger, parseAsString, useQueryStates } from 'nuqs'

export function useArticleFilter() {
  return useQueryStates(
    {
      query: parseAsString.withDefault(''),
      source: parseAsInteger,
      field: parseAsInteger,
      unread: parseAsBoolean.withDefault(false),
    },
    { history: 'push' },
  )
}
