import { Text } from '@mantine/core'

import { PendingButton } from '@/components/ui/PendingButton'

import classes from './SiteRows.module.css'

interface Props<T> {
  sites: T[]
  action: string
  actionLabel: (domain: string) => string
  pendingDomain: string | null
  onAction: (site: T) => void
}

export function SiteRows<T extends { domain: string; articleCount?: number }>({
  sites,
  action,
  actionLabel,
  pendingDomain,
  onAction,
}: Props<T>) {
  return (
    <ul className={classes.rows}>
      {sites.map((site) => (
        <li key={site.domain} className={classes.row}>
          <span className={classes.domain}>{site.domain}</span>
          {site.articleCount !== undefined && (
            <Text size='sm' c='dimmed'>
              {site.articleCount}件
            </Text>
          )}
          <PendingButton
            variant='default'
            size='xs'
            className={classes.button}
            aria-label={actionLabel(site.domain)}
            pending={pendingDomain === site.domain}
            onClick={() => onAction(site)}
          >
            {action}
          </PendingButton>
        </li>
      ))}
    </ul>
  )
}
