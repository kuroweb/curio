import type { ApiQuery, ApiSchema } from '@/lib/api-schema'

export type Article = ApiSchema<'Article.Article'>
export type ArticleList = ApiSchema<'Article.ArticleList'>
export type ArticleQuery = ApiQuery<'ArticleOperations_index'>
export type DailyPick = ApiSchema<'Article.DailyPick'>
