import { Button, VisuallyHidden } from '@mantine/core'

export function OriginalLink({ url }: { url: string | null }) {
  if (url === null || !/^https?:\/\//i.test(url)) return null

  return (
    <Button
      component='a'
      href={url}
      target='_blank'
      rel='noopener noreferrer'
      variant='default'
      size='sm'
      data-reading-original
      rightSection={<span aria-hidden='true'>↗</span>}
    >
      元の記事を開く
      <VisuallyHidden>（新しいタブで開く）</VisuallyHidden>
    </Button>
  )
}
