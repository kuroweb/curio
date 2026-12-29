# curio

自分が興味のある情報を集めて選別する、開発者本人だけが使うキュレーションサービス。
いまは、画面で登録した情報源の RSS と Atom、記事の一覧の Web ページ、Hacker News の投稿を定期的に取得し、貯まった記事を、LLM が日本語でまとめた要点、種類と分野のラベル、サムネイル付きの「すべての記事」の画面で読める。「今日」には、LLM が重要度で組んだ、新聞のような紙面を出す。画面の動きは[情報源](docs/features/source/overview.md)と[記事](docs/features/article/overview.md)、構想と設計の決めごとは [docs/concept.md](docs/concept.md) にある。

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
「稼働状況」の画面（http://localhost:8480/status）で、DB に接続できるか、worker が動いているか、紙面を組めたか、LLM をどれだけ使ったかを確かめられる。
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

相手サイトへの取得は、試し取得、記事のページと画像、リダイレクト先も含めて、すべてプロキシを通す。設定するまで、取得はすべて失敗する。

1. `.env` に `DYNAMIC_PROXY_LIST_URL=<プロキシの一覧の URL>` を書く。一覧は、1行に `host:port:username:password` を1つ書いたテキストにする
2. `just up` を実行する。値が変わったときは、worker が作り直される

- `docker compose config` は値を表示するので、出力を人に見せない
- プロキシの選び方と、使えないときの動きは[情報源の取得](docs/features/source/crawling.md#プロキシ)にある

## LLM を設定する

「今日」の[紙面](docs/features/article/edition.md)と、記事ごとの[要点](docs/features/article/digest.md)、[日本語訳と詳しい要点](docs/features/article/reading-aid.md)は、LLM が書く。worker が、イメージに入っている [Claude Code](https://code.claude.com/docs/en/overview) を、Claude のサブスクリプションのトークンで起動する。設定しなくても「すべての記事」は読めるが、紙面は組まず、要点の代わりに記事の冒頭の文章を出す。日本語訳と詳しい要点は、頼んでも書けない。

1. Claude Code を入れた手元の端末で `claude setup-token` を実行し、ブラウザで許可して、表示されたトークンを控える。有効期間は1年なので、切れる前に発行し直す
2. `.env` に次の変数を書く

   | 変数 | 内容 |
   | --- | --- |
   | `CLAUDE_CODE_OAUTH_TOKEN` | 1で控えたトークン |
   | `EDITION_FIELDS` | 任意。重要度を判断する分野を `<分野>、<分野>` のように書く。画面からも指定でき、[画面の指定を優先する](docs/features/article/edition.md#重視する分野)。どちらもなければ、LLM が候補の記事から読み取る |

3. `just up` を実行する。値が変わったときは、worker が作り直される。`EDITION_FIELDS` を変えたときは、api も作り直される。6時から24時の間なら、5分以内に組み始める

- 使った分は、サブスクリプションの利用枠から引かれる。呼び出しは1日に、紙面が3回まで、[要点](docs/features/article/digest.md)が93回まで（まだ要点のない記事があるときだけ呼び出す）、[新しい分野を探す](docs/features/article/label.md#新しい分野を探す)のが1回、[日本語訳](docs/features/article/reading-aid.md#順番と回数の上限)が20回まで、詳しい要点が30回までである。日本語訳と詳しい要点は、画面で頼んだときだけ呼び出す。[紙面を手動で組み直す](docs/features/article/edition.md#紙面を組み直す)と、これとは別に、紙面が5回まで増える
- 呼び出した回数と費用の目安は、「稼働状況」の画面で[日ごとに確かめられる](docs/features/article/edition.md#llm-の利用量)
- トークンは秘密情報なので、人に見せない

## 使う

1. http://localhost:8480/source で、RSS か Atom の URL を[情報源](docs/features/source/overview.md)として登録する。ほかの RSS リーダーからは、[OPML ファイルでまとめて取り込める](docs/features/source/overview.md#opml-の取り込み)。1分以内に最初の取得が始まる
2. http://localhost:8480 の「今日」で、最新の[紙面](docs/features/article/edition.md)を読む。集めた[記事](docs/features/article/overview.md)は、すべて「すべての記事」にある

## 構成

```mermaid
flowchart LR
  browser["ブラウザ"] --> proxy["proxy（nginx）"]
  proxy -->|/api| api["api（Rails）"]
  proxy -->|それ以外| frontend["frontend（Next.js）"]
  api --> db[("db（PostgreSQL 18）")]
  worker["worker（Solid Queue）"] --> db
  worker --> llm["Anthropic の API（Claude Code から）"]
  worker --> crawl_proxy["外部のプロキシ"] --> feeds["RSS・Atom・一覧のページ・Hacker News・記事のページ・画像"]
```

| 場所 | 内容 |
| --- | --- |
| `volumes/frontend` | Next.js の画面 |
| `volumes/backend` | Rails の API とジョブ。api と worker は同じイメージを別のコマンドで動かす |
| `volumes/api-schema` | TypeSpec で書いた API スキーマ。`generated/` は生成物 |
| `containers` | 開発用の `Dockerfile`、本番用の `Dockerfile.production`、nginx と tbls の設定 |
| `docs` | 機能、構想、コーディング規約、開発と運用の手順 |

ジョブはアプリと同じ DB に置く。定期タスクは `volumes/backend/config/recurring.yml` に書く。

## よく使うコマンド

| やること | コマンド |
| --- | --- |
| lint、型検査、テスト、テーブル定義の文書の照合をまとめて実行する | `just check` |
| backend の lint、脆弱性の検査、テスト | `just rubocop-backend`、`just brakeman-backend`、`just rspec-backend` |
| frontend の lint、型検査、テスト | `just lint-frontend`、`just typecheck-frontend`、`just test-frontend` |
| マイグレーションを適用し、`schema.rb` を更新する | `just migrate` |
| API スキーマを変えたあと、OpenAPI、TypeScript の型、[API の一覧](docs/development/api/schema-generation.md)を作り直す | `just api-schema` |
| マイグレーションを足したあと、[テーブル定義の文書](docs/development/database/schema-generation.md)を作り直す | `just table-docs` |
| Gemfile や package.json を変えたあと、依存を入れ直して起動する | `just reinstall` |

テストは対象を絞れる（例: `just rspec-backend spec/requests`、`just test-frontend tests/features/status/components/StatusPanel.test.tsx`）。

CI は同じコマンドに加えて、[本番用のイメージ](docs/development/operations/production-image.md)の作成と、次の2つを実行する。次の2つは、どちらもファイルを作り直して git の差分を見るので、手元ではコミットしたあとに実行する。

| 確かめること | コマンド |
| --- | --- |
| `schema.rb` が、最初から適用したマイグレーションと一致する | `just check-schema-backend` |
| 生成物が API スキーマと一致する | `just check-api-schema` |

## コミットの前に秘密情報を検査する

このリポジトリは公開しているので、コミットの前に、ステージした差分に秘密情報がないかを [gitleaks](https://github.com/gitleaks/gitleaks) で検査する。フックは [pre-commit](https://pre-commit.com/) が [.pre-commit-config.yaml](.pre-commit-config.yaml) に従って動かし、gitleaks のバージョンも同じファイルで固定する。ホストのリポジトリルートで、次を1回だけ実行する。

```bash
brew install pre-commit
pre-commit install --allow-missing-config
```

- フックは git の共通のディレクトリに入るので、本体と作業ツリーのどちらで実行しても、すべての作業ツリーに効く
- `--allow-missing-config` は、`.pre-commit-config.yaml` がまだないブランチでのコミットを止めないために付ける
- gitleaks は、最初の検査のときに pre-commit がビルドして用意する。コミットせずに検査だけするときは、ステージしてから `pre-commit run` を実行する
- 検査に止められたら、`--no-verify` で回避せず、該当箇所を取り除く
- ルールは、gitleaks の既定のものに、Claude Code のトークンと、`DYNAMIC_PROXY_LIST_URL` に書いた URL を見つけるものを [.gitleaks.toml](.gitleaks.toml) で足している。変数名を付けずに書いたプロキシの一覧の URL と、一覧の中身の行（`host:port:username:password`）は、通ってしまうことがある。検査に通っても、`.env` の値を他のファイルに書き写さない

## 文書の一覧

| 知りたいこと | 文書 |
| --- | --- |
| 機能、設計、開発、運用の文書の一覧 | [文書の索引](docs/overview.md) |
| プロジェクトの用語 | [GLOSSARY.md](docs/GLOSSARY.md) |
| 必ず守る制約、コマンドの実行場所、変更後の確認 | [AGENTS.md](AGENTS.md) |
