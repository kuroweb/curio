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

- 日本語で書く。`it`・`test` は振る舞いを「〜こと」で終え、`context` は条件を「〜とき」「〜場合」で表す。
- クラス、関数、エンドポイントを指す `describe` は、その名前のまま書く。

### 変更の範囲

- 変更は最小の範囲にし、可読性を優先する。

## backend

### 役割

| 種類 | 書くもの | 書かないもの（置く場所） |
| --- | --- | --- |
| controller | パラメータの受け取り、対象の読み込み、service の呼び出し、ジョブの登録、応答の組み立て | 入力の検証と正規化、複数の条件を組み合わせる読み取り、トランザクション（service） |
| model | 関連、scope、DB の制約に対応する `validates`、1つのテーブルで閉じる読み書き | 業務の手順（service）、表示用の整形（controller） |
| service | 業務の手順。入力の検証と正規化、保存、外部との通信、集計 | HTTP の入出力（controller）、再試行と同時実行数の設定（job） |
| job | 非同期実行の入口。対象を読み直して service を呼ぶ | 処理の本体（service） |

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
- 収集、採点、閲覧は同じ記事を扱うので、ほかのモジュールの model を参照してよい。ほかのモジュールの処理が要るときは、写さずにその service を呼ぶ。

### 置き場所と書き方

| 種類 | 置き場所 | 書き方 |
| --- | --- | --- |
| controller | `app/controllers/api/` | `Api::<リソース>Controller`。応答は `render json:` で返す |
| model | `app/models/` | |
| service | `app/services/<モジュール>/` | `<モジュール>::<処理>`。クラスメソッドの `call` を入口にし、`new(...).call` に委ねる |
| job | `app/jobs/`。モジュールに当たるものは `app/jobs/<モジュール>/` | `<処理>Job`。`ApplicationJob` を継承する |

### job

- 再試行するエラーと回数は、ジョブのクラスに `retry_on`・`discard_on` で書く。再試行しないジョブには、その理由をコメントで書く。
- 引数には id など対象を特定する値だけを渡し、`perform` で読み直す。対象が消えていたら何もせずに終える。
- 2回動いても結果が変わらないことを、DB の一意制約と上書き保存で守り、spec で2回実行して確かめる。

### request spec

- 応答を受け取った後に `assert_schema_conform(<ステータス>)` を呼び、要求と応答の両方を契約と突き合わせる。
- 不正な入力で 400 を確かめるときだけは、要求の検証で先に落ちるので、`assert_response_schema_confirm(<ステータス>)` で応答だけを突き合わせる。

## frontend

### 役割と置き場所

| 種類 | 置き場所 | 書くもの | 書かないもの（置く場所） |
| --- | --- | --- | --- |
| page | `app/` | 画面の入口。component の組み立て | 画面の部品と状態（component）、データの取得（api を component から呼ぶ） |
| component | `features/<機能>/components/` | 画面の部品と状態、api の呼び出し、読み込み中と失敗の表示 | HTTP の呼び出しと API のパス（api） |
| api | `features/<機能>/api/` | HTTP の呼び出し、要求と応答の型 | 画面の表示と状態（component） |
| 共通部品 | 部品は `components/`、関数は `lib/` | 2つ以上の機能で使う、機能に依らないもの | 機能ごとの条件分岐（component） |

- 呼び出しは page → component → api の向きにし、共通部品からはほかの種類を呼ばない。
- component のファイル名は PascalCase（`StatusPanel.tsx`）、api はリソースごとに分けて camelCase（`status.ts`）にする。

### API の呼び出し

- HTTP を呼ぶのは api だけにする。ブラウザから、ホストを書かずに `/api` で始まるパスを呼ぶ。
- 型は `types/api-schema.ts` の生成した型に名前を付けて使い、手で書き直さない。キーも変換せず、API の snake_case のまま使う。

### 読み込み中、失敗、0件

- api は、契約にない応答で例外を投げる。component は、失敗を `role='alert'` で表示する。
- 読み込み中、取得の失敗、取得できて0件だったことを、別の表示にする。

### テスト

- `tests/` に、対象と同じディレクトリ構造で `*.test.ts`・`*.test.tsx` として置く。
- 要素は role と表示文言で探す。
- 実際のネットワークには接続せず、`fetch` だけを差し替える。api の関数は差し替えずに通し、失敗の表示も確かめる。

## DB

- テーブル名に機能の接頭辞は付けない。
- テーブルとカラムの `comment` には、定義から読み取れない意味だけを書く。名前で意味が分かるカラムと、Solid Queue のテーブルには付けなくてよい。

| | 書く | 書かない |
| --- | --- | --- |
| テーブル | 1行が何を表すか | 一意の組、外部キー |
| カラム | 値の意味、単位、形式、NULL の意味 | 型、NULL を許すか、既定値 |
| 両方 | | 使われ方（画面、ジョブ）、経緯 |

## API

- モデルとエンドポイントは `<機能>.tsp` に書き、namespace は `Curio.<機能>` にする。
- `@doc` には、型とデコレーターから読み取れない意味だけを書く。値の意味、単位、null の意味、並び、デコレーターで表せない制約が当たる。型、必須かどうか、既定値、使われ方は書かない。
- モデルに `@extension("additionalProperties", false)` を付ける。契約にない項目を返すと、request spec が落ちる。
- 応答の項目は省略可能（`?`）にせず、値がないことがあれば `| null` にする。項目の欠落を request spec で検出できる。
- 要求の既定値は `enabled?: boolean = true` のように TypeSpec に書き、backend が入れる値と揃える。
