import type { ApiQuery, ApiSchema } from '@/lib/api-schema'

export type Article = ApiSchema<'Article.Article'>
export type ArticleList = ApiSchema<'Article.ArticleList'>
export type ArticleQuery = ApiQuery<'ArticleOperations_index'>
export type LatestEdition = ApiSchema<'Article.LatestEdition'>
export type EditionTopic = ApiSchema<'Article.EditionTopic'>
