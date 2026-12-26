# curio

自分が興味のある情報を集めて選別する、開発者本人だけが使うキュレーションサービス。
いまは、画面で登録した情報源の RSS と Atom を定期的に取得し、貯まった記事を「今日」と「すべての記事」の画面で読める。構想と設計の決めごとは [docs/concept.md](docs/concept.md) にある。

## 起動する

Docker、Docker Compose と [just](https://just.systems/man/en/packages.html) が要る。Docker 29.4、Docker Compose 5.1、just 1.57 で動作を確かめている。

```bash
git clone https://github.com/kuroweb/curio.git
cd curio
just prepare
```

`just prepare` は、DB を作ってから全体を起動する。2回目からは `just up` で起動する。
画面が開くまで数秒かかることがある。
http://localhost:8480 を開くと、「今日」の画面が出る。情報源がまだなければ、登録の画面へ案内する。
「稼働状況」の画面（http://localhost:8480/status）で、DB に接続できるかと、worker が動いているかを確かめられる。
起動した直後の worker は「まだ処理していません」と表示される。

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

## プロキシを設定する

相手サイトへの取得は、試しの取得やリダイレクト先も含めて、すべてプロキシを通す。設定するまで、取得はすべて失敗する。

1. `.env` に `DYNAMIC_PROXY_LIST_URL=<プロキシの一覧の URL>` を書く。一覧は、1行に `host:port:username:password` を1つ書いたテキストにする
2. `just up` を実行する。値が変わったときは、worker が作り直される

- 一覧は worker のメモリに1日持ち、その中から無作為に選ぶ。つながらなければ、別の行のプロキシで合計3つまで試す。相手サイトがエラーを返したときは、取り直さない
- プロキシを使えないときは、相手サイトに直接つながずに失敗する。理由は「プロキシ」で始まる文で表示し、10分後に取り直す
- `docker compose config` は値を表示するので、出力を人に見せない

## 情報源を登録する

http://localhost:8480/source で、RSS か Atom の URL を登録する。登録した情報源は、1分以内に worker が最初の取得を行う。

| やること | 動き |
| --- | --- |
| 試しに取得する | 登録する前に取得し、読み取れた件数と先頭20件の題名を表示する。情報源と記事は保存しない |
| 取得間隔を決める | 自動では、最近の投稿の頻度から30分〜24時間の間で決める。固定もできる |
| 休止する | 取得を止める。集めた記事は残す |
| 今すぐ取得 | 次の予定を待たずに取得する。同じ相手サイトへの接続は1つずつ、10秒以上空ける |
| 削除 | 消える記事の件数を確かめてから消す。その情報源だけから集めた記事と既読の記録も消え、ほかの情報源にも載った記事は残る |

- 相手サイトの失敗では、理由を表示し、次の取得まで待つ時間を最大7日まで延ばしていく。成功すると元の間隔に戻る
- 自宅ネットワーク、Tailscale、コンテナの中などのアドレスには接続しない。手元で立てたサーバーの RSS も登録はできるが、取得は失敗する

## 記事を読む

| 画面 | 動き |
| --- | --- |
| 今日 | 公開から7日以内の未読の記事から、日本時間の1日ごとに最大20件を worker が選ぶ。情報源ごとに順番に取り、20件に満たない間は毎分足す。読んでも入れ替わらない |
| すべての記事 | 新着順に50件ずつ読み込む。情報源と未読での絞り込みは URL に残る |

- 題名を押すと、元のページを新しいタブで開き、既読にする。右の丸印で、開かずに既読にする、未読に戻すこともできる
- ブラウザの右クリックや長押しのメニューから開いたときは、既読にならない
- 公開日がないか未来の記事は、curio が初めて見た日時で並べ、「〇月〇日に取得」と表示する

## 構成

```mermaid
flowchart LR
  browser["ブラウザ"] --> proxy["proxy（nginx）"]
  proxy -->|/api| api["api（Rails）"]
  proxy -->|それ以外| frontend["frontend（Next.js）"]
  api --> db[("db（PostgreSQL 18）")]
  worker["worker（Solid Queue）"] --> db
  worker --> crawl_proxy["外部のプロキシ"] --> feeds["RSS・Atom"]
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
