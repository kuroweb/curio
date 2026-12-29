import type { ApiQuery, ApiSchema } from '@/lib/api-schema'

export type Article = ApiSchema<'Article.Article'>
export type ArticleDetail = ApiSchema<'Article.ArticleDetail'>
export type ArticleDetailedDigest = ApiSchema<'Article.ArticleDetailedDigest'>
export type ArticleKind = ApiSchema<'Article.ArticleKind'>
export type ArticleList = ApiSchema<'Article.ArticleList'>
export type ArticleQuery = ApiQuery<'ArticleOperations_index'>
export type ListedArticle = Article & Partial<Pick<FoundArticle, 'matchExcerpt'>>
export type ArticleReadingAidStatus = ApiSchema<'Article.ArticleReadingAidStatus'>
export type ArticleSocialCountKind = ApiSchema<'Article.ArticleSocialCountKind'>
export type ArticleTranslation = ApiSchema<'Article.ArticleTranslation'>
export type Edition = ApiSchema<'Article.Edition'>
export type EditionCandidateList = ApiSchema<'Article.EditionCandidateList'>
export type EditionFieldSetting = ApiSchema<'Article.EditionFieldSetting'>
export type EditionList = ApiSchema<'Article.EditionList'>
export type EditionQuery = ApiQuery<'EditionOperations_index'>
export type EditionRecomposition = ApiSchema<'Article.EditionRecomposition'>
export type EditionRecompositionList = ApiSchema<'Article.EditionRecompositionList'>
export type EditionRecompositionStatus = ApiSchema<'Article.EditionRecompositionStatus'>
export type EditionSummary = ApiSchema<'Article.EditionSummary'>
export type SavedArticleList = ApiSchema<'Article.SavedArticleList'>
export type FoundArticle = ApiSchema<'Article.FoundArticle'>
export type Field = ApiSchema<'Article.Field'>
export type FieldList = ApiSchema<'Article.FieldList'>
export type LatestEdition = ApiSchema<'Article.LatestEdition'>
export type EditionTopic = ApiSchema<'Article.EditionTopic'>
export type SavedArticleQuery = ApiQuery<'SavedArticleOperations_index'>
