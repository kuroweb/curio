# frontend のコーディング規約

frontend のコードとテストを書く開発者と AI エージェント向けに、レイヤーごとに書くもの、置き場所と名前、API の呼び出し、読み込み中と失敗の表示、テストの決まりを定める。

## レイヤー

| レイヤー | 書くもの | 書かないもの（置くレイヤー） |
| --- | --- | --- |
| page（`app/`） | 画面の入口。layout と component の組み立て | 画面の部品と状態（component）、データの取得（component から api を呼ぶ） |
| layout（`components/layouts/`） | 全画面に共通の枠（ナビゲーション、本文の幅、テーマを渡す provider） | 画面ごとの部品と状態（component） |
| component（`features/<機能>/components/`・`hooks/`） | 画面の部品、その画面だけの状態、api の呼び出し、読み込み中と失敗の表示 | HTTP の呼び出しと API のパス（api） |
| api（`features/<機能>/api/`） | HTTP の呼び出し、要求と応答の型 | 画面の表示や状態の都合の処理（component） |
| 共通部品（`components/ui/`・`lib/`） | 機能に依らない部品と関数 | 機能ごとの条件分岐（component） |

## 呼び出しの向き

```mermaid
flowchart LR
  page --> layout
  page --> component
  layout --> component
  component --> api
  layout --> common["共通部品"]
  component --> common
  api --> common
```

HTTP を呼ぶのは api だけである。共通部品からはほかのレイヤーを呼ばない。

## 置き場所と名前

- 画面は `app/<機能>/` の `page.tsx` を入口にし、機能の中の画面はそのサブパスに置く。
- 機能のコードは `features/<機能>/` に置き、中を種類で分ける。ディレクトリは、置くものができたときに作る。

| ディレクトリ | 置くもの | ファイル名 |
| --- | --- | --- |
| `api/` | 要求と応答の型（`types.ts`）、リソースごとの HTTP の呼び出し | リソースは camelCase（`status.ts`） |
| `components/` | 画面の部品 | PascalCase（`StatusPanel.tsx`） |
| `hooks/` | 画面の部品が使う hook | `use` で始める camelCase |
| `lib/` | 機能の中だけで使う小さな関数と定数 | camelCase |

- 画面の状態は component の state と hook に持たせ、React の Context は使わない。

## API の呼び出し

- HTTP は `lib/http-client.ts` の `http` で呼ぶ。ブラウザから、同じホストの `/api` を呼ぶ。
- 要求と応答の型は、`features/<機能>/api/types.ts` で、OpenAPI から生成した型に `lib/api-schema.ts` の `ApiSchema<'<namespace>.<モデル>'>` で名前を付ける。`http` が応答のキーを snake_case から camelCase に変えるので、`ApiSchema` は OpenAPI の型のキーを camelCase にする。
- 要求の本文とクエリパラメータは camelCase で渡し、`http` で snake_case に変える。クエリパラメータの型は `ApiQuery<'<operationId>'>` で付ける。
- component と hook からは `features/<機能>/api/` の関数と型だけを使い、`lib/http-client.ts` を直接呼ばない。
- api の関数は、`http` が `error` を返したら例外を投げる。

## 読み込み中、失敗、0件

- データはブラウザから取るので、読み込み中と失敗は component の中で表示する。失敗は `role='alert'` で出す。
- 送っている間のボタンは `components/ui/PendingButton.tsx` で書く。`Button` の `loading` は `disabled` になり、押したボタンからキーボードの位置が失われる。
- フォームの入力は `@mantine/form` の `useForm` で検証し、誤りを項目の下に出して、最初の誤りの項目へ移る。
- 取得できて対象が0件のときは、取得の失敗と区別して、0件であることを表示する。

## 見た目

- [Mantine](https://mantine.dev/) の部品と、その props で書く。部品で足りない見た目は CSS Modules で書き、使うファイルの隣に `<部品名>.module.css` として置く。
- 配色、文字の大きさ、部品の既定値は `lib/theme.ts` にまとめる。部品と CSS Modules では、`c='dimmed'`、`var(--mantine-color-error)` のようなテーマの値だけを使い、色を直接書かない。
- 配色は画面から選べるので、明暗で変える色は CSS Modules の `light-dark()` で書く。端末の設定だけを見る `prefers-color-scheme` は使わない。
- 塗りつぶしの色は `primary`（既定）と `danger` を使う。ほかの色は、暗い配色で文字とのコントラストが足りなくなる。例外は「すべての記事」のタブで、`features/article/lib/tileColor.ts` の6色を明暗で使い分ける。
- 画面の幅で変える見た目は、`{ base: 1, sm: 2 }` のような props か、CSS Modules の `@media (min-width: $mantine-breakpoint-sm)` で書く。JavaScript で画面の幅や配色を見て描き分けない。サーバーで作った HTML と食い違い、表示がちらつく。
- 本文の幅は、layout が1080pxまでに抑える。文章やフォームのように狭くしたい画面は、その画面の中で `maw` を付ける。
- 画面の見出し、読み込み中、0件、失敗、リンクのボタンは `components/ui/` の部品で揃える。

### 情報の性質と見せ方

記事と話題の情報は、性質ごとに `features/article/components/` の部品1つで出し、画面ごとに見た目を書かない。

| 情報 | 部品 | 見せ方 |
| --- | --- | --- |
| タグ | `ArticleLabels` | 地を付けず、薄い字の前に `#` |
| 情報源 | `ArticleOrigin` | 本文と同じ色。1行に収まらなければ省く |
| 日時 | `ArticleOrigin` | 情報源より小さく薄い字 |
| いいねやブックマークの数 | `SocialCounts` | 情報源と日時の並びに、薄い字のサービスの名前と、太字の数 |
| 紙面の日付 | `EditionDate` | 本文と同じ色の太字 |
| LLM が書いた要点と要約 | `Summary` | 本文と同じ色。途中で切らない |
| 記事の冒頭の文章 | `Excerpt` | 引用として、左に線を引いた薄い字。3行まで |
| 重要と見た理由 | `Reason` | 旗の印を付けた薄い字 |
| 題名 | `lib/title.ts` の `articleTitle` | 訳した題名があれば、それを出す |
| 元の題名 | `OriginalTitle` | 題名のすぐ下に、小さく薄い字 |
| 検索に合った言葉 | `MarkedText` | 黄色の地。既読でも本文と同じ色の字 |

- 違いは、形、太さ、位置、記号で付ける。色だけで分けない。既読にすると字の色が揃うので、色だけの違いは消える。
- タグは押せないので、角の丸い枠や下線のような、ボタンやリンクに見える形にしない。
- 行や話題の全体に広げたリンクの中に、別の行き先のリンクを置くときは、下線を引く。
- 題名、文章、名前は、切れ目のない長い識別子や URL でも横にはみ出さないよう、`overflow-wrap: anywhere` で折り返すか、1行で省く。

### サーバーコンポーネントと Mantine

Mantine の部品はクライアントコンポーネントで、サーバーコンポーネントからも描画できる。次の3つはサーバーコンポーネントでは動かない。

| 動かないもの | 書き方 |
| --- | --- |
| `Menu.Item` のような `.` でつないだ部品 | `MenuItem` のような1つの名前の部品を使う |
| `component={Link}` や `onClick` のように、関数を渡す props | リンクのボタンは `components/ui/LinkButton.tsx` を使う。ほかは component に分け、`'use client'` を付ける |
| `useDisclosure` のような hook | component に分け、`'use client'` を付ける |

- page は、サーバーコンポーネントのままにする。

## テスト

Vitest のテストの決まりを書く。画面から Rails と DB までを通して確かめるテストは、[E2E テスト](e2e.md) に従う。

- Vitest・React Testing Library・jsdom を使い、関数と同期 component、Client Component の振る舞いを検証する。非同期 Server Component と、実ブラウザ上の画面遷移は対象外である。
- `tests/` に、対象と同じディレクトリ構造で `*.test.ts`・`*.test.tsx` として置く。
- `describe`・`it`・`test`・`expect`・`vi` は `vitest` から明示的に import する。
- 部品は `tests/render.tsx` の `render` で描画する。Mantine の部品は、テーマを渡す provider の外では動かない。
- 共通の準備は `tests/setup.ts` に置く。Next.js の API は一括でモックせず、必要な依存だけを各テストで制御する。
- 要素は role と表示文言で探し、操作には `@testing-library/user-event` を使う。
- 実際のネットワークには接続せず、`fetch` だけを差し替える。api の関数は差し替えずに通す。
- フォームは実際の入力と送信を通して、必須項目、送信データ、成功時の終了、失敗時の入力の保持を確かめる。

## 代表コード

レイヤーの書き分けや置き場所に迷ったら、次のコードを見本にできる。

| 何の例か | ファイル |
| --- | --- |
| component を組み立てるだけの page | [`page.tsx`](../../../volumes/frontend/app/page.tsx) |
| 読み込み中と失敗を中で表示する component | [`StatusPanel.tsx`](../../../volumes/frontend/features/status/components/StatusPanel.tsx) |
| `http` で API を呼ぶ、リソースごとの api | [`status.ts`](../../../volumes/frontend/features/status/api/status.ts) |
| 全機能が使う HTTP クライアント | [`http-client.ts`](../../../volumes/frontend/lib/http-client.ts) |
| 入力を検証して送るフォーム | [`SourceForm.tsx`](../../../volumes/frontend/features/source/components/SourceForm.tsx) |
| `fetch` だけを差し替え、表示文言で確かめるテスト | [`StatusPanel.test.tsx`](../../../volumes/frontend/tests/features/status/components/StatusPanel.test.tsx) |
