import { SourceEditor } from '@/features/source/components/SourceEditor'

export default async function Page({ params }: PageProps<'/source/[id]'>) {
  const { id } = await params

  return (
    <main>
      <h1>情報源の変更</h1>
      <SourceEditor id={Number(id)} />
    </main>
  )
}
