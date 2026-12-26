# curio

自分が興味のある情報を集めて選別する、開発者本人だけが使うキュレーションサービス。
いまは土台だけがあり、画面には稼働状況だけが表示される。構想と設計の決めごとは [docs/concept.md](docs/concept.md) にある。

## 起動する

Docker、Docker Compose と [just](https://just.systems/man/en/packages.html) が要る。Docker 29.4、Docker Compose 5.1、just 1.57 で動作を確かめている。

```bash
git clone https://github.com/kuroweb/curio.git
cd curio
just prepare
```

`just prepare` は、DB を作ってから全体を起動する。2回目からは `just up` で起動する。
画面が開くまで数秒かかることがある。
http://localhost:8480 を開くと、DB に接続できるかと、worker が最後に定期タスクを処理した時刻が表示される。
時刻は1分ごとに進む。起動した直後は「まだ処理していません」と表示される。

| やること | コマンド |
| --- | --- |
| 起動する | `just up` |
| 止める（DB は残る） | `just down` |
| 状態を見る | `just ps` |
| ログを見る | `just logs` |
| 環境名と URL を見る | `just url` |
| 再起動する | `just restart-all`、`just restart api` |
| コンテナの標準入出力につなぐ | `just attach api` |

- 起動してもマイグレーションは適用されない。ブランチを切り替えたあとは、必要なら `just migrate` を実行する
- `just prepare` の前に `just up` を実行すると、画面は開くが、API がエラーを返し、worker は終了する。`just up` 自体は成功するので、`just ps` に worker があるかを確かめる。`just prepare` を実行すれば直る
- ポートを変えるときは、`.env.example` を `.env` に写して `CURIO_PORT` を変える
- git の作業ツリーごとに環境を分けて並列に開発するときは、[作業ツリーで並列に開発する](docs/development/orca/worktree.md) の手順で準備する
- ホストに公開するのは、`127.0.0.1` のプロキシのポートだけである

just がないときは、`justfile` にあるコマンドをそのまま実行する。初回の準備と起動は次のとおり。

```bash
docker compose run --rm api bin/rails db:prepare
docker compose up -d
```

## 構成

```mermaid
flowchart LR
  browser["ブラウザ"] --> proxy["proxy（nginx）"]
  proxy -->|/api| api["api（Rails）"]
  proxy -->|それ以外| frontend["frontend（Next.js）"]
  api --> db[("db（PostgreSQL 18）")]
  worker["worker（Solid Queue）"] --> db
```

| 場所 | 内容 |
| --- | --- |
| `volumes/frontend` | Next.js の画面 |
| `volumes/backend` | Rails の API とジョブ。api と worker は同じイメージを別のコマンドで動かす |
| `volumes/api-schema` | TypeSpec で書いた API 定義。`generated/` は生成物 |
| `containers` | 開発用の `Dockerfile`、本番用の `Dockerfile.production`、nginx の設定 |
| `docs` | 構想、コーディング規約、開発と運用の手順 |

ジョブはアプリと同じ DB に置く。定期タスクは `volumes/backend/config/recurring.yml` に書く。

## よく使うコマンド

| やること | コマンド |
| --- | --- |
| lint、型検査、テストをまとめて実行する | `just check` |
| backend の lint、脆弱性の検査、テスト | `just rubocop-backend`、`just brakeman-backend`、`just rspec-backend` |
| frontend の lint、型検査、テスト | `just lint-frontend`、`just typecheck-frontend`、`just test-frontend` |
| マイグレーションを適用し、`schema.rb` を更新する | `just migrate` |
| API 定義を変えたあと、OpenAPI と TypeScript の型を作り直す | `just api-schema` |
| Gemfile や package.json を変えたあと、依存を入れ直して起動する | `just reinstall` |

テストは対象を絞れる（例: `just rspec-backend spec/requests`、`just test-frontend tests/features/status/components/StatusPanel.test.tsx`）。

CI は同じコマンドに加えて、[本番用のイメージ](docs/development/operations/production-image.md)の作成と、次の2つを実行する。次の2つは、どちらもファイルを作り直して git の差分を見るので、手元ではコミットしたあとに実行する。

| 確かめること | コマンド |
| --- | --- |
| `schema.rb` が、最初から適用したマイグレーションと一致する | `just check-schema-backend` |
| 生成物が API 定義と一致する | `just check-api-schema` |

## 文書の一覧

| 知りたいこと | 文書 |
| --- | --- |
| 構想、設計の決めごと、今後の予定 | [concept.md](docs/concept.md) |
| 必ず守る制約、コマンドの実行場所、変更後の確認 | [AGENTS.md](AGENTS.md) |
| コンポーネントをまたぐ名前、コメント、テストの説明文の決まり | [共通のコーディング規約](docs/development/common/coding-conventions.md) |
| Rails の API とジョブの書き方 | [backend のコーディング規約](docs/development/backend/coding-conventions.md) |
| Next.js の画面の書き方 | [frontend のコーディング規約](docs/development/frontend/coding-conventions.md) |
| TypeSpec での API の定義の仕方 | [API の定義ルール](docs/development/api/coding-conventions.md) |
| テーブルとカラムの定義の仕方 | [DB の定義ルール](docs/development/database/coding-conventions.md) |
| 作業ツリーごとの環境の準備と片付け | [作業ツリーで並列に開発する](docs/development/orca/worktree.md) |
| 変更の API が 403 を返す条件と、`curl` での試し方 | [他サイトからの操作への守り](docs/development/backend/request-protection.md) |
| PR の自動レビューの起動条件と準備 | [PR の自動レビュー](docs/development/cicd/code-review.md) |
| 本番用のイメージの作り方と動かし方 | [本番用のイメージ](docs/development/operations/production-image.md) |
