import { parseAsBoolean, parseAsInteger, useQueryStates } from 'nuqs'

export function useArticleFilter() {
  return useQueryStates(
    { source: parseAsInteger, unread: parseAsBoolean.withDefault(false) },
    { history: 'push' },
  )
}
