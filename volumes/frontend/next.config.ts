import type { NextConfig } from 'next'

const nextConfig: NextConfig = {
  // 既定の左下では、スマートフォンの幅で画面下のナビゲーションに重なる。
  devIndicators: { position: 'top-right' },
  output: 'standalone',
  poweredByHeader: false,
  // next dev が volumes/frontend/AGENTS.md を作り、リポジトリ直下のものと決まりが分かれるのを防ぐ。
  agentRules: false,
  experimental: {
    agentUpgrade: false,
    optimizePackageImports: ['@mantine/core', '@mantine/hooks'],
  },
  // <Image> の変換だけでなく、/_next/image の経路も無効になる。
  images: { unoptimized: true },
}

export default nextConfig
