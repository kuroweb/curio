# AGENTS.md

起動手順、構成、コマンドは [README.md](README.md)、設計の決めごとは [docs/concept.md](docs/concept.md)、いまの機能の動きは [docs/features/](docs/overview.md#機能) を読む。文書の一覧は [docs/overview.md](docs/overview.md) にある。
リリースの確認や不具合の調査で production の状態が要るときは、[MCP の `ai-k8s-viewer`、`ai-logs-viewer`、`ai-db-viewer` で自分で見る](docs/development/operations/deploy.md#production-の状態を見る)。使えない環境では、推測で進めずに人に頼む。
設計を変えるとき、または実装と食い違うときは、勝手に進めず確認する。

## 守ること

- 公開リポジトリである。秘密情報、個人情報、内部のホスト名や IP、関心事（トピックや情報源の設定）をコミットしない
- [コミットの前の検査](README.md#コミットの前に秘密情報を検査する)に止められたら、`--no-verify` で回避せず、該当箇所を取り除く
- 業務の処理は Rails の API に置く。Next.js では Server Actions、画像の最適化、独自の API ルートを使わない
- GET では状態を変えない。CORS は許可しない。`CrossSiteRequestGuard` と `config.hosts` を弱めない
- API は TypeSpec を先に直す。`volumes/api-schema/generated`、`volumes/frontend/types/api-schema.ts`、`docs/development/api/schema/`、`docs/development/database/schema/` は生成物なので手で直さない。request spec では `assert_schema_conform` で API スキーマと突き合わせる
- ジョブは2回動いても結果が変わらないようにし、再試行するかどうかを種類ごとに決める。Active Job の書き方に揃え、Solid Queue 固有の機能は同時実行数の制限だけにする
- 日時の列はタイムゾーン付きにする（`t.datetime` でそうなる）
- 使わない抽象化や空のモジュールを先に作らない

## コマンドの実行場所

- 依存の導入、更新、調査、アプリの起動、lint、テストは、下の表のコンテナで行う。ホストで `bundle`・`npm`・`npx`・`rails`・`rspec` などを実行せず、依存を入れない
- ホストでは、ファイルの編集と検索、Git と GitHub CLI、`just` と Docker Compose、pre-commit を使ってよい

| 対象 | Compose service | コンテナで実行するツール |
| --- | --- | --- |
| Next.js / TypeScript | `frontend` | Node.js、npm、npx、Next.js、TypeScript、ESLint、openapi-typescript |
| Rails の API と、backend 共通の依存とテスト | `api` | Ruby、Bundler、Rails、RSpec、RuboCop、Brakeman |
| Solid Queue の worker 固有の調査 | `worker` | Ruby、Bundler、Rails（コードは `api` と共通） |
| E2E テスト | `e2e`（`just up` では起動しない） | Playwright（失敗の記録を読む `npx playwright trace` は `frontend`） |
| API スキーマ（TypeSpec） | `api-schema`（`just up` では起動しない） | Node.js、npm、TypeSpec |

## コーディング規約

| 触るコード | 読む規約 |
| --- | --- |
| `volumes/backend/` | [docs/development/backend/coding-conventions.md](docs/development/backend/coding-conventions.md)<br>[docs/development/common/coding-conventions.md](docs/development/common/coding-conventions.md) |
| `volumes/frontend/` | [docs/development/frontend/coding-conventions.md](docs/development/frontend/coding-conventions.md)<br>[docs/development/common/coding-conventions.md](docs/development/common/coding-conventions.md) |
| `volumes/api-schema/` | [docs/development/api/coding-conventions.md](docs/development/api/coding-conventions.md)<br>[docs/development/common/coding-conventions.md](docs/development/common/coding-conventions.md) |
| migration（`db/migrate`、`schema.rb`） | [docs/development/database/coding-conventions.md](docs/development/database/coding-conventions.md)<br>[docs/development/common/coding-conventions.md](docs/development/common/coding-conventions.md) |
| `containers/` | [docs/development/common/coding-conventions.md](docs/development/common/coding-conventions.md) |

- コードを書く・直す前に、上の表で当たる規約を必ず読み、規約に合う既存実装を見本にする。規約は既存コードや自分の好みより優先し、規約に合わない既存コードを真似しない
- 規約で決まっていないことや、規約と食い違う依頼は、自分で判断せずに確認する
- PR を出す前に、変更を規約と突き合わせる

## 変更後チェックリスト

- 変更が対象のコンポーネントに閉じているか
- 機能の動き、手順、構成に影響があるとき、[文書の決まり](docs/overview.md#文書)に従って正本の文書と参照リンクを更新したか
- 必要なテストか、最低限の動作確認をしたか
- 監視と運用への影響を確認したか

## 変更したら確かめること

API スキーマを変えたら `just api-schema`、マイグレーションを足したら `just migrate` と `just table-docs` を実行する。そのうえで、`just check` で lint、型検査、テスト、テーブル定義の文書の照合を実行する。CI も同じ `just` のコマンドで確かめる。

作業ツリーの環境は `just` で操作する。`docker compose` に `-p` や `COMPOSE_PROJECT_NAME` を渡して、他の環境を操作しない。
