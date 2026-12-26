interface Props {
  message: string | null
}

export function ReactionError({ message }: Props) {
  if (message === null) return null

  return (
    <p role='alert' className='pb-3 text-sm text-error'>
      既読の状態を保存できませんでした: {message}
    </p>
  )
}
