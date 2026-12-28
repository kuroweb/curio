import { useEffect, useState } from 'react'

import { todayInJapan } from '@/lib/format'

const CHECK_INTERVAL_MS = 60_000

export function useToday(): string {
  const [today, setToday] = useState(todayInJapan)

  // 次の0時までのタイマーは、端末が眠っている間は進まない。
  useEffect(() => {
    const timer = setInterval(() => setToday(todayInJapan()), CHECK_INTERVAL_MS)
    return () => clearInterval(timer)
  }, [])

  return today
}
