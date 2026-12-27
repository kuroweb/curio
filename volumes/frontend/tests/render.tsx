import { Fragment } from 'react'
import type { ReactNode } from 'react'

import { MantineProvider } from '@mantine/core'
import { render as testingLibraryRender } from '@testing-library/react'

import { theme } from '@/lib/theme'

import type { RenderOptions } from '@testing-library/react'

export function render(ui: ReactNode, { wrapper: Wrapper = Fragment }: RenderOptions = {}) {
  return testingLibraryRender(ui, {
    wrapper: ({ children }: { children: ReactNode }) => (
      <MantineProvider theme={theme} env='test'>
        <Wrapper>{children}</Wrapper>
      </MantineProvider>
    ),
  })
}
