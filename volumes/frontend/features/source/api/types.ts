import type { ApiSchema } from '@/lib/api-schema'

export type Source = ApiSchema<'Source.Source'>
export type SourceList = ApiSchema<'Source.SourceList'>
export type CreateSourceRequest = ApiSchema<'Source.CreateSourceRequest'>
export type UpdateSourceRequest = ApiSchema<'Source.UpdateSourceRequest'>
export type DeletionPreview = ApiSchema<'Source.DeletionPreview'>
export type TrialFetch = ApiSchema<'Source.TrialFetch'>
export type FetchMethod = ApiSchema<'Source.FetchMethod'>
export type SearchAttribute = ApiSchema<'Source.SearchAttribute'>
export type CreateTrialFetchRequest = ApiSchema<'Source.CreateTrialFetchRequest'>
export type OpmlImport = ApiSchema<'Source.OpmlImport'>
export type ExcludedSite = ApiSchema<'Source.ExcludedSite'>
export type ExcludedSiteList = ApiSchema<'Source.ExcludedSiteList'>
export type ExcludedSiteDeletionPreview = ApiSchema<'Source.ExcludedSiteDeletionPreview'>
export type UnreadableSite = ApiSchema<'Source.UnreadableSite'>
export type UnreadableSiteList = ApiSchema<'Source.UnreadableSiteList'>
