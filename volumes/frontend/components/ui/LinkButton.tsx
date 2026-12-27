'use client'

import type { ComponentProps } from 'react'

import { Button } from '@mantine/core'
import Link from 'next/link'

import type { ButtonProps } from '@mantine/core'

type Props = ButtonProps & Omit<ComponentProps<typeof Link>, keyof ButtonProps>

// サーバーコンポーネントから Button に component={Link} を渡すと、関数を渡せずに描画が失敗する。
export function LinkButton(props: Props) {
  return <Button component={Link} {...props} />
}
