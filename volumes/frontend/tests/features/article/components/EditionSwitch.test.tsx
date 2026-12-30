import { screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { expect, it, vi } from 'vitest'

import { EditionSwitch } from '@/features/article/components/EditionSwitch'
import { EDITION_PATH, TODAY_PATH } from '@/features/article/lib/path'
import { render } from '@/tests/render'

const push = vi.hoisted(() => vi.fn<(path: string) => void>())
vi.mock('next/navigation', () => ({ useRouter: () => ({ push }) }))

it.each([
  [TODAY_PATH, '今日', '一覧', EDITION_PATH],
  [EDITION_PATH, '一覧', '今日', TODAY_PATH],
] as const)(
  '%s では「%s」を選んだ状態にし、「%s」で %s へ移ること',
  async (value, current, other, path) => {
    push.mockClear()
    render(<EditionSwitch value={value} />)
    expect(screen.getByRole('radio', { name: current })).toBeChecked()

    await userEvent.click(screen.getByRole('radio', { name: other }))

    expect(push).toHaveBeenCalledExactlyOnceWith(path)
  },
)
