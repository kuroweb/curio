import type { ComponentProps, MouseEvent } from 'react'

import { Button, Loader } from '@mantine/core'

type Props = ComponentProps<typeof Button<'button'>> & { pending: boolean }

// Button の loading は disabled になり、押したボタンからキーボードの位置が失われる。
export function PendingButton({ pending, onClick, children, ...props }: Props) {
  const handleClick = (event: MouseEvent<HTMLButtonElement>) => {
    if (pending) event.preventDefault()
    else onClick?.(event)
  }

  return (
    <Button
      {...props}
      aria-disabled={pending || undefined}
      leftSection={pending && <Loader size='xs' color='currentColor' aria-hidden='true' />}
      onClick={handleClick}
    >
      {children}
    </Button>
  )
}
