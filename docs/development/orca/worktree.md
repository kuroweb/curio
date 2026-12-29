# 作業ツリーで並列に開発する

開発者と AI エージェント向けに、作業ツリーごとの環境の準備と片付けの手順を解説する。
起動してからの操作は、本体と同じく [README の「起動する」](../../../README.md#起動する) のコマンドで行う。

git の作業ツリーごとに、コンテナ、DB、ポートが分かれる。

## 環境を準備する

[Orca](https://github.com/stablyai/orca) で作業ツリーを作ると、[orca.yaml](../../../orca.yaml) の setup が `.env` に次の変数を書く。再実行しても値は変わらない。

| 変数 | 値 |
| --- | --- |
| `COMPOSE_PROJECT_NAME` | `curio-<ディレクトリ名>`。ディレクトリ名は小文字にし、英数字、`_`、`-` だけを残す。何も残らなければ、代わりに番号を付ける。別のリポジトリに同じ名前の作業ツリーがあっても混ざらない。`curio-` で始まらない値があれば、この値に変える |
| `CURIO_PORT` | 8481 から順に、本体、他の作業ツリー、起動中のアプリが使っていない番号 |
| `DYNAMIC_PROXY_LIST_URL`、`CLAUDE_CODE_OAUTH_TOKEN` | 本体の `.env` にあれば、その値。本体の `.env` から引き継ぐのは、この2つだけである。あとから本体に設定したときは、作業ツリーで `just setup` と `just up` を実行する |

作業ツリーでも、最初に `just prepare` を実行する。Orca を使わずに `git worktree add` で作ったときは、その前に `just setup` を実行する。just がないときは、`.env` に上の変数を手で書く。

トークンを引き継いだ作業ツリーでは、起動中に集めた記事があれば、本体とは別に、1日に[紙面](../../features/article/edition.md#回数の上限)を3回まで、[要点](../../features/article/digest.md#書く時刻と回数の上限)を93回まで LLM に書かせ、[新しい分野](../../features/article/label.md#新しい分野を探す)を1回探させ、同じ利用枠を使う。

setup の前に起動すると、環境名はディレクトリ名、ポートは本体と同じ 8480 になる。
`docker compose` では、シェルの `COMPOSE_PROJECT_NAME` と `COMPOSE_FILE` が `.env` より優先される。`just` はこれらを無視する。

## 環境を片付ける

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
