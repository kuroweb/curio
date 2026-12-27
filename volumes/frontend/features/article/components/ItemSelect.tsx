import { NativeSelect } from '@mantine/core'

import type { NativeSelectProps } from '@mantine/core'

interface Props extends Omit<NativeSelectProps, 'value' | 'onChange' | 'data'> {
  label: string
  missingLabel: string
  items: { id: number; name: string }[] | null
  value: number | null
  onChange: (value: number | null) => void
}

export function ItemSelect({ label, missingLabel, items, value, onChange, ...props }: Props) {
  const missing = value !== null && !items?.some((item) => item.id === value)

  return (
    <NativeSelect
      {...props}
      aria-label={label}
      value={value ?? ''}
      onChange={(event) => onChange(event.target.value === '' ? null : Number(event.target.value))}
    >
      <option value=''>{`すべての${label}`}</option>
      {missing && <option value={value}>{items === null ? '読み込み中' : missingLabel}</option>}
      {items?.map((item) => (
        <option key={item.id} value={item.id}>
          {item.name}
        </option>
      ))}
    </NativeSelect>
  )
}
