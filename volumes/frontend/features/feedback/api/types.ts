import type { ApiSchema } from '@/lib/api-schema'

export type CreateReactionRequest = ApiSchema<'Feedback.CreateReactionRequest'>
export type ReactionKind = CreateReactionRequest['kind']
