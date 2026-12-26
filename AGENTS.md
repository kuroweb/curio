# AGENTS.md

起動手順、構成、コマンドは [README.md](README.md)、設計の決めごとは [docs/concept.md](docs/concept.md) を読む。
設計を変えるとき、または実装と食い違うときは、勝手に進めず確認する。

## 守ること

- 公開リポジトリである。秘密情報、個人情報、内部のホスト名や IP、関心事（トピックや情報源の設定）をコミットしない
- 業務の処理は Rails の API に置く。Next.js では Server Actions、画像の最適化、独自の API ルートを使わない
- GET では状態を変えない。CORS は許可しない。`CrossSiteRequestGuard` と `config.hosts` を弱めない
- API は TypeSpec を先に直す。`volumes/api-schema/generated` と `volumes/frontend/types/api-schema.ts` は生成物なので手で直さない。request spec では `assert_schema_conform` で契約と突き合わせる
- ジョブは2回動いても結果が変わらないようにし、再試行するかどうかを種類ごとに決める。Active Job の書き方に揃え、Solid Queue 固有の機能は同時実行数の制限だけにする
- 日時の列はタイムゾーン付きにする（`t.datetime` でそうなる）
- 使わない抽象化や空のモジュールを先に作らない

## 変更したら確かめること

`just check` で lint、型検査、テストを実行する。API 定義を変えたら `just api-schema`、マイグレーションを足したら `just migrate` も実行する。CI も同じ `just` のコマンドで確かめる。

作業ツリーの環境は `just` で操作する。`docker compose` に `-p` や `COMPOSE_PROJECT_NAME` を渡して、他の環境を操作しない。
