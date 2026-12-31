import { parseAsBoolean, parseAsInteger, parseAsString, useQueryStates } from 'nuqs'

export function useArticleFilter() {
  return useQueryStates(
    {
      query: parseAsString.withDefault(''),
      source: parseAsInteger,
      tab: parseAsInteger,
      unread: parseAsBoolean.withDefault(false),
    },
    { history: 'push' },
  )
}
