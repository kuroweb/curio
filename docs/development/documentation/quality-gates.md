# 文書の品質ゲート

生成する文書は、生成し直した結果とコミットした文書を比べて、古いまま残るのを止める。

[ci.yml](../../../.github/workflows/ci.yml) の `generated_files` ジョブが、すべての Pull Request で次の2つを動かす。片方が落ちても、もう片方の結果も出る。コマンドはホストのリポジトリルートで実行する。

## API スキーマの照合

`just check-api-schema` が、TypeSpec の書式を確かめ、OpenAPI・frontend の型・[API の一覧](../api/schema/README.md)を作り直す。書式が違うか、差分が出ると落ちる。

落ちたら `just api-schema` で作り直し、同じ PR にコミットする。

## テーブル定義の照合

`just check-table-docs` が、schema.rb を空の test 用 DB に流し込み、次の2つを検査する。`tbls diff` は `tbls lint` が落ちても動く。`just check` でも同じ検査をする。

| 検査 | コマンド | 落ちるとき |
| --- | --- | --- |
| 説明の書き漏れ | `tbls lint` | 説明のないテーブル・カラムがある（`id`・`created_at`・`updated_at` と Solid Queue のテーブルを除く） |
| 生成し忘れ・手での直し | `tbls diff` | 生成し直した結果とコミットした文書が違う。ファイルの過不足も含む |

### 落ちたときの手順

```mermaid
flowchart TD
  fail["テーブル定義の照合が落ちる"] --> which{"どちらが落ちたか"}
  which -- "tbls lint" --> comment["comment を付ける migration を書く"]
  which -- "tbls diff" --> regen["just table-docs で生成し直す"]
  comment --> migrate["just migrate で schema.rb を書き出す"]
  migrate --> regen
  regen --> commit["migration・schema.rb・文書を同じ PR にコミットする"]
```

1. **説明の書き漏れ**: ログに説明のないテーブル・カラムが出る。[DB の定義ルール](../database/coding-conventions.md) に従って comment を付ける migration を書き、`just migrate` で schema.rb を書き出す。
2. **生成し忘れ・手での直し**: `just table-docs` で生成し直してコミットする。手で直した箇所は消えるので、残したい内容は comment か tbls の設定に移す。
3. **他の PR との衝突**: schema.rb と生成した文書の両方が衝突したら、schema.rb を解いてから `just table-docs` で文書を作り直す。文書の衝突を手で解かない。

落ちたときのログは次の形になる。

```text
public.articles.title: column comment required.

1 detected
```

### 防げないもの

| 防げないもの | 理由と補い |
| --- | --- |
| 説明の中身の誤り | 検査は説明があるかしか見ない。PR の文書の差分で、説明を読んでレビューする |
| コードの意味が変わったのに説明が古いこと | schema.rb が変わらないと差分は出ない。振る舞いを変えるときは、関係するカラムの説明も確かめる |

## まだ入れていないゲート

起きていない問題のために、CI の時間と例外の管理を増やさない。取りこぼしが出たら入れる。

| ゲート | 入れていない理由 |
| --- | --- |
| 手で書いた文書と一次情報の照合 | 古いまま残った文書が見つかっていない。変更時は [文書の書き方](writing.md#更新) に従い、変えた名前を `docs/` から探す |
| リンク・見出しへのリンクの検査 | 今は切れが 0 件。変更時は [文書の書き方](writing.md#更新) に従い、旧リンクを検索して直す |
| markdownlint | 書式の問題が見つかっていない |
| Mermaid の構文検査 | 構文の誤りが見つかっていない |
| textlint | 表記の問題が見つかっていない。用語は [GLOSSARY.md](../../../GLOSSARY.md) にそろえる |
