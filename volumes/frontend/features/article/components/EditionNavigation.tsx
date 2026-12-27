import Link from 'next/link'

import { formatDay } from '@/lib/format'

import { EDITION_PATH } from '../lib/path'

import type { Edition } from '../api/types'

export function EditionNavigation({ edition }: { edition: Edition }) {
  const { previousIssuedOn, nextIssuedOn } = edition
  if (previousIssuedOn === null && nextIssuedOn === null) return null

  return (
    <nav
      aria-label='前後の紙面'
      className='flex flex-wrap justify-between gap-2 border-t border-base-300 pt-4'
    >
      {previousIssuedOn !== null && (
        <Link href={`${EDITION_PATH}/${previousIssuedOn}`} className='btn btn-sm' rel='prev'>
          <span aria-hidden='true'>←</span>
          <span className='sr-only'>前の紙面: </span>
          {formatDay(previousIssuedOn)}
        </Link>
      )}
      {nextIssuedOn !== null && (
        <Link href={`${EDITION_PATH}/${nextIssuedOn}`} className='btn ml-auto btn-sm' rel='next'>
          <span className='sr-only'>次の紙面: </span>
          {formatDay(nextIssuedOn)}
          <span aria-hidden='true'>→</span>
        </Link>
      )}
    </nav>
  )
}
