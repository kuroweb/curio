import Link from 'next/link'

export function Header() {
  return (
    <header>
      <nav aria-label='メイン'>
        <Link href='/'>curio</Link>
        <Link href='/source'>情報源</Link>
      </nav>
    </header>
  )
}
