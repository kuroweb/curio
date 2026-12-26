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
- ホストに公開するのは、`127.0.0.1` のプロキシのポートだけである

just がないときは、`justfile` にあるコマンドをそのまま実行する。初回の準備と起動は次のとおり。

```bash
docker compose run --rm api bin/rails db:prepare
docker compose up -d
```

## 並列に開発する

git の作業ツリーごとに、コンテナ、DB、ポートが分かれる。[Orca](https://github.com/stablyai/orca) で作業ツリーを作ると、`orca.yaml` の setup が `.env` に次の2つを書く。再実行しても値は変わらない。本体の `.env` はコピーしない。

| 変数 | 値 |
| --- | --- |
| `COMPOSE_PROJECT_NAME` | `curio-<ディレクトリ名>`。ディレクトリ名は小文字にし、英数字、`_`、`-` だけを残す。何も残らなければ、代わりに番号を付ける。別のリポジトリに同じ名前の作業ツリーがあっても混ざらない。`curio-` で始まらない値があれば、この値に変える |
| `CURIO_PORT` | 8481 から順に、本体、他の作業ツリー、起動中のアプリが使っていない番号 |

作業ツリーでも、最初に `just prepare` を実行する。Orca を使わずに `git worktree add` で作ったときは、その前に `just setup` を実行する。just がないときは、`.env` に上の2つを手で書く。

setup の前に起動すると、環境名はディレクトリ名、ポートは本体と同じ 8480 になる。
`docker compose` では、シェルの `COMPOSE_PROJECT_NAME` と `COMPOSE_FILE` が `.env` より優先される。`just` はこれらを無視する。

| やること | コマンド |
| --- | --- |
| 作業ツリーのコンテナと DB を消す | `just archive` |
| 消えた作業ツリーの環境を一覧にする | `just orphans` |
| 一覧の環境のコンテナを消す（DB は残る） | `just down-orphans` |

- Orca で作業ツリーを消すと、`just archive` が実行される。本体と、setup をしていない作業ツリーでは、何も消さずに失敗する
- `just archive` を通さずに作業ツリーを消したときは、`just orphans` で一覧を確かめてから `just down-orphans` を実行する
- 残った DB は自動では消さない。`docker volume ls` で探し、`docker volume rm <環境名>_db` で消す
- 環境は名前だけで見分ける。同じディレクトリ名の作業ツリーを別の場所に作ったり、`.env` を別の作業ツリーから写したりすると、DB を共有し、`just archive` で両方の DB が消える
- イメージはどのコマンドでも消えない。不要なら `docker image rm` で消す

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

| やること | コマンド |
| --- | --- |
| lint、型検査、テストをまとめて実行する | `just check` |
| backend の lint、脆弱性の検査、テスト | `just rubocop-backend`、`just brakeman-backend`、`just rspec-backend` |
| frontend の lint、型検査、テスト | `just lint-frontend`、`just typecheck-frontend`、`just test-frontend` |
| マイグレーションを適用し、`schema.rb` を更新する | `just migrate` |
| API 定義を変えたあと、OpenAPI と TypeScript の型を作り直す | `just api-schema` |
| Gemfile や package.json を変えたあと、依存を入れ直して起動する | `just reinstall` |

テストは対象を絞れる（例: `just rspec-backend spec/requests`、`just test-frontend tests/features/status/components/StatusPanel.test.tsx`）。

CI は同じコマンドに加えて、[本番用のイメージ](#本番用のイメージ)の作成と、次の2つを実行する。次の2つは、どちらもファイルを作り直して git の差分を見るので、手元ではコミットしたあとに実行する。

| 確かめること | コマンド |
| --- | --- |
| `schema.rb` が、最初から適用したマイグレーションと一致する | `just check-schema-backend` |
| 生成物が API 定義と一致する | `just check-api-schema` |

## 他サイトからの操作への守り

ログイン機能はなく、届く範囲をネットワークで絞って使う。それとは別に、本人のブラウザが開いた他サイトのページからの操作を、次のように防ぐ。

- `APP_HOST` と違う Host の要求を、Rails が拒否する
- GET、HEAD、OPTIONS 以外の要求は、`Sec-Fetch-Site` と `Origin` が同じオリジンを示すときだけ通す。両方ないときも拒否する
- CORS は許可しない。GET では状態を変えない

ブラウザは変更の要求に必ず `Origin` を付けるので、両方ない要求は画面からの操作ではない。`curl` で変更の API を試すときは、`-H 'Origin: http://localhost:8480'` を付ける。ポートは `just url` で確かめる。

## 本番用のイメージ

```bash
just build-production-image backend
just build-production-image frontend
```

`curio-backend:production` と `curio-frontend:production` ができる。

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
