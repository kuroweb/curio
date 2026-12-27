import react from '@vitejs/plugin-react'
import { defineConfig } from 'vitest/config'

export default defineConfig({
  plugins: [react()],
  resolve: { tsconfigPaths: true },
  test: {
    environment: 'jsdom',
    include: ['tests/**/*.test.{ts,tsx}'],
    setupFiles: ['./tests/setup.ts'],
    // Mantine の部品を初めて描画するテストは、負荷が高いと既定の5秒を超える。
    testTimeout: 15_000,
    unstubGlobals: true,
  },
})
