import { useLocalStorage } from '@mantine/hooks'

export type ArticleLayout = 'detail' | 'title'

export function useArticleLayout() {
  return useLocalStorage<ArticleLayout>({
    key: 'curio-article-layout',
    defaultValue: 'detail',
    deserialize: (value) => (value === 'title' ? 'title' : 'detail'),
    serialize: (value) => value,
  })
}
