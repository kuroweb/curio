import { Group } from '@mantine/core'

import { LinkButton } from '@/components/ui/LinkButton'
import { formatDay } from '@/lib/format'

import { EDITION_PATH } from '../lib/path'

import type { Edition } from '../api/types'

interface Props {
  edition: Edition
  label: string
}

export function EditionNavigation({ edition, label }: Props) {
  const { previousIssuedOn, nextIssuedOn } = edition
  if (previousIssuedOn === null && nextIssuedOn === null) return null

  return (
    <Group component='nav' aria-label={label} justify='space-between' gap='xs'>
      {previousIssuedOn !== null && (
        <LinkButton
          href={`${EDITION_PATH}/${previousIssuedOn}`}
          rel='prev'
          variant='default'
          size='sm'
          aria-label={`前の紙面: ${formatDay(previousIssuedOn)}`}
          leftSection={<span aria-hidden='true'>←</span>}
        >
          {formatDay(previousIssuedOn)}
        </LinkButton>
      )}
      {nextIssuedOn !== null && (
        <LinkButton
          href={`${EDITION_PATH}/${nextIssuedOn}`}
          rel='next'
          variant='default'
          size='sm'
          ml='auto'
          aria-label={`次の紙面: ${formatDay(nextIssuedOn)}`}
          rightSection={<span aria-hidden='true'>→</span>}
        >
          {formatDay(nextIssuedOn)}
        </LinkButton>
      )}
    </Group>
  )
}
