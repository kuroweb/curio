# backend のコーディング規約

backend（api と worker）のコードを書く開発者と AI エージェント向けに、レイヤーごとに書くもの、置き場所と名前、controller と job の書き方、エラー処理、request spec の決まりを定める。

## レイヤー

| レイヤー | 書くもの | 書かないもの（置くレイヤー） |
| --- | --- | --- |
| controller | パラメータの受け取り、対象の読み込み（`find`）、service の呼び出し、job の投入、1つの model への単純な読み取り（`order` など）、応答の組み立て | 入力の検証と正規化（service の Writer）、複数の条件を組み合わせる読み取りと集計（service）、トランザクション（service） |
| model | 関連、scope、属性の既定値、DB の制約に対応する `validates`（`presence` など） | 入力の形式、上限、選択肢の検証と正規化（service の Writer）、表示用の整形（controller）、業務の手順（service） |
| service | 業務の手順。入力の検証と正規化と保存、条件の判定、複数の条件を組み合わせる読み取り、相手サイトからの取得と保存、通知の送信、集計 | HTTP の入出力（controller）、非同期実行の設定（job） |
| job | 非同期実行の入口。対象を読み直して service を呼ぶ。定期起動では、対象を選んで対象ごとの job を積む | 取得、保存、通知、集計の処理の本体（service） |

## 呼び出しの向き

```mermaid
flowchart LR
  controller --> service
  controller --> model
  controller --> job
  job --> service
  service --> model
  service --> job
```

controller と job が service を呼び、service が model を読み書きする。model への書き込みは必ず service を通す。service は、次の段階を非同期にするときだけ job を積む。model からほかのレイヤーは呼ばない。

## 置き場所と名前

| 種類 | 置き場所 | 名前 |
| --- | --- | --- |
| API の controller | `app/controllers/api/v1/<機能>/` | `Api::V1::<機能>::<リソースの複数形>Controller`。リソースごとに1つ置き、`Api::ApplicationController` を継承する。稼働状況のように1つしかないリソースは単数形にする |
| model | `app/models/` | |
| 入力の検証と保存 | `app/services/<機能>/<モデル>/` | `<機能>::<モデル>::Writer` |
| 条件の判定 | `app/services/<機能>/<モデル>/` | `<機能>::<モデル>::Matcher` |
| 複数の条件を組み合わせる読み取り | `app/services/<機能>/search/` | `<機能>::Search::<読み取るもの>` |
| 相手サイトからの取得と保存 | `app/services/<機能>/crawling/` | `<機能>::Crawling::` の下で、取得を `Crawler`、応答の解析を `Parser`、保存を `Syncer`、接続を `Client`・`Proxy` に分ける |
| 通知の送信 | `app/services/<機能>/notification/` | `<機能>::Notification::<通知するもの>Notifier`。送信先への接続は別のクラスに分ける |
| 集計 | `app/services/<機能>/aggregation/` | `<機能>::Aggregation::<集計するもの>` |
| job | `app/jobs/<機能>/` | 呼ぶ service と同じ名前空間に `<処理>Job` で置く。定期起動で対象ごとの job を積む job は `Enqueue<積む job>` にする |

- 特定の機能に属さないものは、`<機能>` の段を省く。`Api::V1::StatusController`、`WorkerHeartbeat::Writer`、`HeartbeatJob` が例である。
- 機能と同じ名前の model があるときは、service を model の名前の下にそのまま置く。`Article::Writer`、`Source::Crawling::Parser` が例で、`Article::Article::Writer` のように名前を重ねない。
- 手順を1つ持つ service は、クラスメソッドの `call` を入口にし、`new(...).call` に委ねる。
- job は `ApplicationJob` を継承し、Active Job の書き方で書く。
- ディレクトリは、置くものができたときに作る。

## controller

- パラメータは `params.permit`・`params.expect` で受け取る。
- 応答は `render json:` に、model や service の結果を `as_json` で組み立てて渡す。jbuilder のビューは使わない。

## job

- queue は [ジョブの決めごと](../../concept.md#ジョブの決めごと) のとおりに分ける。
- 再試行するエラーと回数は `retry_on`・`discard_on` に、重ねて実行しない設定は `limits_concurrency` に、実行時間の上限は `perform` の中の `Timeout.timeout` に書く。
- 引数には id など JSON にできる値だけを渡し、`perform` で対象を読み直す。対象が消えていたら何もせずに終える。

## エラー処理

- 入力が不正なとき、Writer は利用者に見せる日本語の文言を付けて `ArgumentError` を投げる。controller は `rescue_from ArgumentError` で、その文言を 400 の応答に入れる。
- それ以外の例外は `Api::ApplicationController` の `rescue_from` に任せる。`ActiveRecord::RecordInvalid` は 400、`ActiveRecord::RecordNotUnique` は 409、`ActiveRecord::RecordNotFound` は 404、ほかの例外はログに残して 503 を返す。`ActiveRecord::RecordInvalid` の処理は、最初に要る API と一緒に足す。
- エラーの本文は `{ error: { code:, message:, details: } }` にする。

## request spec

- レスポンスの後に `assert_schema_conform(<ステータス>)` を呼び、リクエストとレスポンスを OpenAPI で検証する。
- 不正な入力を送って 400 を確かめる spec は、リクエストの検証で先に落ちるので、`assert_response_schema_confirm(<ステータス>)` でレスポンスだけ検証する。

## 代表コード

レイヤーの書き分けや置き場所に迷ったら、次のコードを見本にできる。

| 何の例か | ファイル |
| --- | --- |
| model を読んで応答を返すだけの controller | [`status_controller.rb`](../../../volumes/backend/app/controllers/api/v1/status_controller.rb) |
| model に書き込む service | [`worker_heartbeat/writer.rb`](../../../volumes/backend/app/services/worker_heartbeat/writer.rb) |
| service を呼ぶだけの job | [`heartbeat_job.rb`](../../../volumes/backend/app/jobs/heartbeat_job.rb) |
| 入力を検証して保存する Writer | [`source/writer.rb`](../../../volumes/backend/app/services/source/writer.rb) |
| 相手サイトから取得して保存する service | [`source/crawling/syncer.rb`](../../../volumes/backend/app/services/source/crawling/syncer.rb) |
| 定期起動で対象ごとの job を積む job | [`source/crawling/enqueue_sync_job.rb`](../../../volumes/backend/app/jobs/source/crawling/enqueue_sync_job.rb) |
| 応答を API スキーマと突き合わせる request spec | [`status_spec.rb`](../../../volumes/backend/spec/requests/api/v1/status_spec.rb) |
