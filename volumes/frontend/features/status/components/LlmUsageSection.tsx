import {
  Stack,
  Table,
  TableTbody,
  TableTd,
  TableTh,
  TableThead,
  TableTr,
  Text,
  Title,
} from '@mantine/core'

import { formatCount, formatDay } from '@/lib/format'

import type { LlmDailyUsage, LlmPurpose } from '../api/types'

const PURPOSES: Record<LlmPurpose, string> = {
  edition: '紙面',
  edition_recomposition: '紙面の組み直し',
  article_digest: '要点',
  article_detailed_digest: '詳しい要点',
  article_translation: '日本語訳',
  article_field_discovery: '新しいタグを探す',
  topic_deep_dive: '話題の深掘り',
  recomposed_topic_deep_dive: '組み直した紙面の話題の深掘り',
}

// 1回が1セントに満たないこともあるので、小数点以下を3桁まで出す。
function formatCost(usd: number): string {
  return `${usd.toLocaleString('ja-JP', { minimumFractionDigits: 3, maximumFractionDigits: 3 })}ドル`
}

export function LlmUsageSection({ days }: { days: LlmDailyUsage[] }) {
  return (
    <Stack component='section' aria-labelledby='llm-usage' gap='sm' maw={720} mt='xl'>
      <Title order={2} id='llm-usage'>
        LLM の利用量
      </Title>
      <Text size='sm' c='dimmed'>
        費用は Claude Code
        が見積もった目安で、請求される額ではありません。応答のなかった呼び出しの費用は含みません。
      </Text>
      <Table aria-labelledby='llm-usage' withTableBorder verticalSpacing='sm'>
        <TableThead>
          <TableTr>
            <TableTh scope='col'>日付</TableTh>
            <TableTh scope='col' ta='right'>
              回数
            </TableTh>
            <TableTh scope='col' ta='right'>
              費用の目安
            </TableTh>
          </TableTr>
        </TableThead>
        <TableTbody>
          {days.map(({ date, callCount, costUsd, purposes }, index) => (
            <TableTr key={date}>
              <TableTd>
                <Text fw={600}>{index === 0 ? `今日 ${formatDay(date)}` : formatDay(date)}</Text>
                {purposes.map((usage) => (
                  <Text key={usage.purpose} size='sm' c='dimmed'>
                    {PURPOSES[usage.purpose]} {formatCount(usage.callCount)}回{' '}
                    {formatCost(usage.costUsd)}
                  </Text>
                ))}
              </TableTd>
              <TableTd ta='right' valign='top' style={{ whiteSpace: 'nowrap' }}>
                {formatCount(callCount)}回
              </TableTd>
              <TableTd ta='right' valign='top' style={{ whiteSpace: 'nowrap' }}>
                {formatCost(costUsd)}
              </TableTd>
            </TableTr>
          ))}
        </TableTbody>
      </Table>
    </Stack>
  )
}
