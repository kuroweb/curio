# コーディング規約

コードを書く開発者と AI エージェント向けに、コードの書き方、役割の分け方、置き場所を定める。
必ず守る制約は [AGENTS.md](../AGENTS.md)、モジュール分けとジョブの設計は [concept.md](concept.md) にあり、食い違うときはそちらを優先する。

## 共通

### 名前

- 1つのものには英語の名前を1つ決め、backend・frontend・DB・API で同じ名前を使う。稼働状況は、API が `Curio.Status` と `/api/status`、backend が `Api::StatusController`、frontend が `features/status/` である。
- [BE の内部構成](concept.md#beの内部構成) のモジュールに当たるものは、その表の名前（`source`、`article` など）を使う。

### コメント

- コードを読んでも分からない理由（外部仕様の制約、回避策、一見おかしく見える判断の根拠）だけを1行で書く。
- コードの言い換え、経緯や変更履歴、docs や PR 本文にある説明、区切り、コメントアウトしたコードは書かない。

| 書く | 書かない |
| --- | --- |
| `# DATABASE_URL は test でも development の DB を指してしまうので、開発用には使わない。` | `# Initialize the Rails application.`（コードの言い換え） |
| `# Sec-Fetch-Site は HTTPS か localhost でしか送られないので、Origin も見る。` | `# worker は同じイメージを bin/jobs で起動する。`（README にある説明） |

### テストの説明文

- 日本語で書く。RSpec の `shared_examples` も含む。`it`・`test` は振る舞いを「〜こと」で終え、`context` は条件を「〜とき」「〜場合」で表す。
- クラス、関数、エンドポイントを指す `describe` は、その名前のまま書く。

### 変更の範囲

- 変更は最小の範囲にし、可読性を優先する。

## backend

### 役割

| 種類 | 書くもの | 書かないもの（置く場所） |
| --- | --- | --- |
| controller | パラメータの受け取り、対象の読み込み、service の呼び出し、ジョブの登録、応答の組み立て | 入力の検証と正規化、複数の条件を組み合わせる読み取り、トランザクション（service） |
| model | 関連、scope、属性の既定値、DB の制約に対応する `validates`、1つのテーブルで閉じる読み書き | 業務の手順（service）、表示用の整形（controller） |
| service | 業務の手順。入力の検証と正規化、保存、外部との通信、集計 | HTTP の入出力（controller）、再試行と同時実行数の設定（job） |
| job | 非同期実行の入口。対象を読み直して service を呼ぶ。定期起動では、対象を選んで対象ごとの job を積む | 処理の本体（service） |

```mermaid
flowchart LR
  controller --> service
  controller --> model
  controller --> job
  job --> service
  job --> model
  service --> model
  service --> job
```

- 1つの model を読み書きするだけなら、service を作らずに model を直接呼ぶ。`HeartbeatJob` が例である。
- model からほかの種類は呼ばない。
- service が job を積むのは、次の段階を非同期にするときだけにする。
- 収集、採点、閲覧は同じ記事を扱うので、ほかのモジュールの model を参照してよい。ほかのモジュールの処理が要るときは、写さずにその service を呼ぶ。

### 置き場所と書き方

| 種類 | 置き場所 | 書き方 |
| --- | --- | --- |
| controller | `app/controllers/api/` | `Api::<リソース>Controller`。パラメータは `params.permit`・`params.expect` で受け取る。応答は `as_json` で組み立てて `render json:` に渡し、jbuilder は使わない |
| model | `app/models/` | |
| service | `app/services/<モジュール>/` | `<モジュール>::<処理>`。クラスメソッドの `call` を入口にし、`new(...).call` に委ねる |
| job | `app/jobs/`。モジュールに当たるものは `app/jobs/<モジュール>/` | `<処理>Job`。定期起動で対象ごとの job を積むものは `Enqueue<積む job>`。`ApplicationJob` を継承する |

### job

- 再試行するエラーと回数は、ジョブのクラスに `retry_on`・`discard_on` で書く。重ねて実行しない設定は `limits_concurrency` に、実行時間の上限は `perform` の中の `Timeout.timeout` に書く。
- queue は [ジョブの決めごと](concept.md#ジョブの決めごと) のとおりに分ける。
- 引数には id など対象を特定する値だけを渡し、`perform` で読み直す。対象が消えていたら何もせずに終える。

### request spec

- 応答を受け取った後に `assert_schema_conform(<ステータス>)` を呼び、要求と応答の両方を契約と突き合わせる。
- 不正な入力で 400 を確かめるときだけは、要求の検証で先に落ちるので、`assert_response_schema_confirm(<ステータス>)` で応答だけを突き合わせる。

### 代表コード

| 何の例か | ファイル |
| --- | --- |
| model を読んで応答を返すだけの controller | [`status_controller.rb`](../volumes/backend/app/controllers/api/status_controller.rb) |
| 応答を契約と突き合わせる request spec | [`status_spec.rb`](../volumes/backend/spec/requests/api/status_spec.rb) |

## frontend

### 役割

| 種類 | 書くもの | 書かないもの（置く場所） |
| --- | --- | --- |
| page（`app/`） | 画面の入口。layout と component の組み立て | 画面の部品と状態（component）、データの取得（component から api を呼ぶ） |
| layout（`components/layouts/`） | 全画面に共通の枠（ヘッダー、サイドバー） | 画面ごとの部品と状態（component） |
| component（`features/<機能>/components/`・`hooks/`） | 画面の部品、その画面だけの状態、api の呼び出し、読み込み中と失敗の表示 | HTTP の呼び出しと API のパス（api） |
| api（`features/<機能>/api/`） | HTTP の呼び出し、要求と応答の型 | 画面の表示や状態の都合の処理（component） |
| 共通部品（`components/ui/`・`lib/`） | 機能に依らない部品と関数 | 機能ごとの条件分岐（component） |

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

共通部品からはほかの種類を呼ばない。

### 置き場所と名前

- 画面は `app/<機能>/` の `page.tsx` を入口にし、機能の中の画面はそのサブパスに置く。
- 機能のコードは `features/<機能>/` に置き、中を種類で分ける。ディレクトリは、置くものができたときに作る。

| ディレクトリ | 置くもの | ファイル名 |
| --- | --- | --- |
| `api/` | 要求と応答の型（`types.ts`）、リソースごとの HTTP の呼び出し | リソースは camelCase（`status.ts`） |
| `components/` | 画面の部品 | PascalCase（`StatusPanel.tsx`） |
| `hooks/` | 画面の部品が使う hook | `use` で始める camelCase |
| `lib/` | 機能の中だけで使う小さな関数と定数 | camelCase |

- 画面の状態は component の state と hook に持たせ、React の Context は使わない。

### API の呼び出し

- HTTP を呼ぶのは api だけにする。ブラウザから、ホストを書かずに `/api` で始まるパスを呼ぶ。
- 型は `types/api-schema.ts` の生成した型に名前を付けて使い、手で書き直さない。キーも変換せず、API の snake_case のまま使う。

### 読み込み中、失敗、0件

- データはブラウザから取るので、読み込み中と失敗は component の中で表示する。失敗は `role='alert'` で出す。
- 取得できて対象が0件のときは、取得の失敗と区別して、0件であることを表示する。

### テスト

- Vitest・React Testing Library・jsdom を使い、関数と同期 component、Client Component の振る舞いを検証する。非同期 Server Component、実ブラウザ上の画面遷移、E2E は対象外である。
- `tests/` に、対象と同じディレクトリ構造で `*.test.ts`・`*.test.tsx` として置く。
- `describe`・`it`・`test`・`expect`・`vi` は `vitest` から明示的に import する。
- 共通の準備は `tests/setup.ts` に置く。Next.js の API は一括でモックせず、必要な依存だけを各テストで制御する。
- 要素は role と表示文言で探し、操作には `@testing-library/user-event` を使う。
- 実際のネットワークには接続せず、`fetch` だけを差し替える。api の関数は差し替えずに通す。
- フォームは実際の入力と送信を通して、必須項目、送信データ、成功時の終了、失敗時の入力の保持を確かめる。

### 代表コード

| 何の例か | ファイル |
| --- | --- |
| component を組み立てるだけの page | [`page.tsx`](../volumes/frontend/app/page.tsx) |
| 読み込み中と失敗を中で表示する component | [`StatusPanel.tsx`](../volumes/frontend/features/status/components/StatusPanel.tsx) |
| `fetch` だけを差し替え、表示文言で確かめるテスト | [`StatusPanel.test.tsx`](../volumes/frontend/tests/features/status/components/StatusPanel.test.tsx) |

## DB

- テーブル名に機能の接頭辞は付けない。
- テーブルとカラムの `comment` には、定義から読み取れない意味だけを書く。名前で意味が分かるカラムと、Solid Queue のテーブルには付けなくてよい。

| | 書く | 書かない |
| --- | --- | --- |
| テーブル | 1行が何を表すか | 一意の組、外部キー |
| カラム | 値の意味、単位、形式、NULL の意味、外部サイトの ID ならどのサイトの何の ID か | 型、NULL を許すか、既定値、選択肢の一覧 |
| 両方 | | 使われ方（画面、通知、ジョブ）、経緯、文書への案内 |

## API

- モデルとエンドポイントは `<機能>.tsp` に書き、namespace は `Curio.<機能>` にする。機能をまたぐモデルは `common.tsp`（`Curio.Common`）に置く。
- `@doc` には、型とデコレーターから読み取れない意味だけを書く。

| 書く | 書かない |
| --- | --- |
| 値の意味、単位、null の意味、選択肢の意味、並び、デコレーターで表せない制約（要素ごとの長さ、項目どうしの条件）、保存するときの変換 | 型、必須かどうか、デコレーターで書いた制約、TypeSpec に書いた既定値、使われ方（画面）、経緯 |

- モデルに `@extension("additionalProperties", false)` を付ける。契約にない項目を返すと、request spec が落ちる。`...Record<never>` は `additionalProperties: { not: {} }` を出力するので使わない。
- 応答の項目は省略可能（`?`）にせず、値がないことがあれば `| null` にする。項目の欠落を request spec で検出できる。
- 要求の既定値は `enabled?: boolean = true` のように TypeSpec に書く。backend は OpenAPI の既定値を読まないので、実装が入れる既定値と同じ値にする。
