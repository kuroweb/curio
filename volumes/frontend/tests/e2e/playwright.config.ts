import { defineConfig, devices } from '@playwright/test'

export default defineConfig({
  // すべてのシナリオが1つの DB を使うので、同時に流さない。
  workers: 1,
  use: {
    ...devices['Desktop Chrome'],
    baseURL: 'http://localhost',
    screenshot: 'only-on-failure',
    trace: 'retain-on-failure',
  },
})
