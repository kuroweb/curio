# curio

自分が興味のある情報を集めて選別する、開発者本人だけが使うキュレーションサービス。
いまは土台だけがあり、画面には稼働状況だけが表示される。構想と設計の決めごとは [docs/concept.md](docs/concept.md) にある。

## 起動する

Docker と Docker Compose が要る。Docker 29.4 と Docker Compose 5.1 で動作を確かめている。

```bash
git clone https://github.com/kuroweb/curio.git
cd curio
docker compose up -d --build --wait
```

http://localhost:8480 を開くと、DB に接続できるかと、worker が最後に定期タスクを処理した時刻が表示される。
時刻は1分ごとに進む。起動した直後は「まだ処理していません」と表示される。

| やること | コマンド |
| --- | --- |
| 止める（DB は残る） | `docker compose down` |
| DB ごと消す | `docker compose down -v` |
| ログを見る | `docker compose logs -f api worker` |

- ポートを変えるときは、`.env.example` を `.env` に写して `CURIO_PORT` を変える
- 2つ目の作業ツリーで同時に動かすときは、`.env` に `COMPOSE_PROJECT_NAME` と別の `CURIO_PORT` を書く。DB も別になる
- ホストに公開するのは、`127.0.0.1` のプロキシのポートだけである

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
| `docs` | 構想と設計 |

ジョブはアプリと同じ DB に置く。定期タスクは `volumes/backend/config/recurring.yml` に書く。

## よく使うコマンド

```bash
# backend の lint とテスト
docker compose run --rm --no-deps api sh -c 'bin/rubocop && bin/brakeman -q --no-pager'
docker compose run --rm -e RAILS_ENV=test api sh -c 'bin/rails db:test:prepare && bundle exec rspec'

# frontend の lint、型検査、テスト
docker compose run --rm --no-deps frontend sh -c 'npm run lint && npm run typecheck && npm test'

# マイグレーションを適用し、schema.rb を更新する
docker compose run --rm migrate bin/rails db:migrate

# API 定義を変えたあと、OpenAPI と TypeScript の型を作り直す
docker compose run --rm --build api-schema sh -c 'npm run format && npm run build'
docker compose run --rm --no-deps frontend npm run generate:api-types

# Gemfile や package.json を変えたあと、依存を入れ直して起動する
docker compose up -d --build --renew-anon-volumes --wait
```

## 他サイトからの操作への守り

ログイン機能はなく、届く範囲をネットワークで絞って使う。それとは別に、本人のブラウザが開いた他サイトのページからの操作を、次のように防ぐ。

- `APP_HOST` と違う Host の要求を、Rails が拒否する
- GET、HEAD、OPTIONS 以外の要求は、`Sec-Fetch-Site` と `Origin` が同じオリジンを示すときだけ通す。両方ないときも拒否する
- CORS は許可しない。GET では状態を変えない

ブラウザは変更の要求に必ず `Origin` を付けるので、両方ない要求は画面からの操作ではない。`curl` で変更の API を試すときは、`-H 'Origin: http://localhost:8480'` を付ける。

## 本番用のイメージ

```bash
docker build -t curio-backend -f containers/backend/Dockerfile.production volumes/backend
docker build -t curio-frontend -f containers/frontend/Dockerfile.production volumes/frontend
```

どちらも UID 1000 で動き、3000 番で待ち受ける。frontend に設定は要らない。backend には次の環境変数を渡す。

| 環境変数 | 内容 |
| --- | --- |
| `APP_HOST` | 許可する Host の名前。1つだけ |
| `DATABASE_URL` | PostgreSQL の接続先 |
| `SECRET_KEY_BASE` | Rails の秘密鍵。`openssl rand -hex 64` で作る |

| 役割 | コマンド |
| --- | --- |
| api | 指定しない（イメージの既定） |
| worker | `bin/jobs` |
| マイグレーション | `bin/rails db:migrate` |

- api と worker は、未適用のマイグレーションがあると起動せずに終了する。先にマイグレーションを適用する
- 入口のプロキシは、`Host` を変えずに渡し、`X-Forwarded-Proto` を付ける。TLS を終端するのに付けないと、`Origin` が一致せず変更の要求が拒否される
- 死活確認は `/up` で行う。`Host` ヘッダーに `APP_HOST` を指定する
