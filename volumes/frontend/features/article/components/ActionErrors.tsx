import { Text } from '@mantine/core'

export function ActionErrors({ errors }: { errors: string[] }) {
  return errors.map((error) => (
    <Text key={error} role='alert' size='sm' c='error' pb='sm'>
      {error}
    </Text>
  ))
}
