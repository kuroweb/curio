import { Text } from '@mantine/core'

import { formatDay } from '@/lib/format'

interface Props {
  id?: string
  issuedOn: string
}

export function EditionDate({ id, issuedOn }: Props) {
  return (
    <Text id={id} component='time' dateTime={issuedOn} size='sm' fw={600}>
      {formatDay(issuedOn)}
    </Text>
  )
}
