import type { NextConfig } from 'next'

const nextConfig: NextConfig = {
  output: 'standalone',
  poweredByHeader: false,
  // 画像の最適化は使わない。/_next/image も無効になる。
  images: { unoptimized: true },
}

export default nextConfig
