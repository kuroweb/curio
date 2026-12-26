import { http } from '@/lib/http-client'

import type { CreateReactionRequest } from './types'

export async function createReaction(body: CreateReactionRequest): Promise<void> {
  // スマートフォンでは、開いた先のタブに移った時点でこの画面の通信が打ち切られることがある。
  const { error } = await http('/api/v1/feedback/reactions', {
    method: 'POST',
    body,
    keepalive: true,
  })
  if (error) throw new Error(error.message)
}
