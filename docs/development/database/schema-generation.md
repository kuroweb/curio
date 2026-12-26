# テーブル定義の生成

## 全体の流れ

```mermaid
sequenceDiagram
  actor dev as 開発者
  participant rails as Rails（api）
  participant devdb as 開発用 DB
  participant testdb as 空の test 用 DB
  participant tbls as tbls
  participant ci as CI（Pull Request）

  dev->>rails: comment を付けた migration を書き、just migrate
  rails->>devdb: テーブル定義を変える
  rails-->>dev: schema.rb を書き出す
  dev->>rails: just table-docs
  rails->>testdb: schema.rb を流し込む
  tbls->>testdb: テーブル定義と comment を読む
  tbls-->>dev: テーブル定義（Markdown）を schema/ に出す
  dev->>ci: migration・schema.rb・テーブル定義を同じ PR に push
  ci->>tbls: just check-table-docs
  tbls-->>ci: comment の書き漏れ、生成し忘れ・手での直し
```

[tbls](https://github.com/k1LoW/tbls) が読むのは、schema.rb を流し込んだ空の test 用 DB だけである。開発用 DB には別のブランチの migration や手作業の変更が入りうるので、読まない。手元でも CI でも、テーブル定義は schema.rb だけで決まる。

設定は [containers/tbls/config.yml](../../../containers/tbls/config.yml) にある。アプリと同じ DB に入る Solid Queue のテーブルは、gem が定義を決めるので含めない。

## 運用

コマンドはホストのリポジトリルートで実行する。

| やること | コマンド | 注意 |
| --- | --- | --- |
| 生成 | `just table-docs` | test 用 DB のデータは消える。schema.rb を読むので、migration を足したときは先に `just migrate` を実行する |
| 照合 | `just check-table-docs` | comment の書き漏れ（`tbls lint`）と、生成し忘れ・手での直し（`tbls diff`）を検出する。test 用 DB のデータは消える。`just check` と Pull Request でも同じ照合が動く |

テーブル定義は [`docs/development/database/schema/`](schema/README.md) に出る。

どちらも test 用 DB を作り直すので、`just rspec-backend` と同時に実行しない。

## ルール

- 生成したテーブル定義は手で直さない。直したいときは comment を変えて生成し直す。
- migration・schema.rb・生成したテーブル定義は、同じ PR にコミットする。
- テーブルとカラムの説明は、DB の comment にだけ書く。書き方は [DB の定義ルール](coding-conventions.md) に従う。
- tbls の設定には、文章や手で保つ一覧（`comments:`・`viewpoints:`・`relations:`・`dict:`）を書かない。`comments:` は説明の正本を二つにし、`viewpoints:` と `relations:` は機能の overview.md の「テーブル一覧」と重なり、`dict:` は tbls を上げるたびに訳し漏れが出る。
