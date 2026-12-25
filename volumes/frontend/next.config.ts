import type { NextConfig } from 'next'

const nextConfig: NextConfig = {
  output: 'standalone',
  poweredByHeader: false,
  // next dev が volumes/frontend/AGENTS.md を作るのを止める。決まりはリポジトリ直下の AGENTS.md に置く。
  agentRules: false,
  experimental: { agentUpgrade: false },
  // 画像の最適化は使わない。/_next/image も無効になる。
  images: { unoptimized: true },
}

export default nextConfig
