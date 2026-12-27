import { parseAsStringLiteral } from 'nuqs'

import type { ArticleKind } from '../api/types'

export const KIND_LABELS: Record<ArticleKind, string> = {
  release: 'リリース',
  incident: '障害・脆弱性',
  news: 'ニュース',
  guide: '解説',
  experience: '体験談',
  opinion: '意見',
  research: '研究・調査',
  tool: 'ツール・作品',
}

export const KINDS = Object.keys(KIND_LABELS) as ArticleKind[]

export const parseAsKind = parseAsStringLiteral(KINDS)
