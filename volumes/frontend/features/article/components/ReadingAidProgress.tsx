import { Group, Loader, Text } from '@mantine/core'

interface Props {
  writing: boolean
  label: string
}

export function ReadingAidProgress({ writing, label }: Props) {
  return (
    <div role='status'>
      {writing && (
        <Group gap='xs'>
          <Loader size='xs' aria-hidden='true' />
          <Text size='sm'>{label}</Text>
        </Group>
      )}
    </div>
  )
}
