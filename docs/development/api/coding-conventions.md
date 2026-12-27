# API の定義ルール

API を追加・変更する開発者と AI エージェント向けに、TypeSpec で API を定義するときの決まりを定める。

## 機能ごとにファイルと namespace を分ける

機能のモデルとエンドポイントは `<機能>.tsp` に書き、namespace は `Curio.<機能>` にする。機能をまたぐモデルは `common.tsp`（`Curio.Common`）に置く。パスは `/api/v1/` で始める。

## description は日本語で書く

- API 全体、タグ、エンドポイント、パラメーター、応答、モデル、項目、enum、scalar のすべてに付ける。
- いまの動きを短く、具体的に書く。「id」に「ID」のような、名前の言い換えだけにしない。
- 用語は [GLOSSARY.md](../../../GLOSSARY.md) に合わせ、対応する DB の列のコメントと食い違わせない。

| 書く | 書かない |
| --- | --- |
| 値の意味、単位、null と空の意味、選択肢の意味、並び、デコレーターで表せない上限と制約（要素ごとの長さ、項目どうしの条件）、保存するときの変換、失敗する条件 | 型、必須か、デコレーターで書いた制約、TypeSpec に書いた既定値、使われ方（画面）、経緯 |

| 対象 | 書く場所 |
| --- | --- |
| API 全体、タグ | `main.tsp` の `@doc` と `@tagMetadata` |
| エンドポイント、パラメーター、モデル、項目、scalar | それぞれの `@doc` |
| モデル、enum、scalar を型にする項目 | 型の `@doc`。null を返す、既定値がある、型の説明では足りないときは、項目にも書く |
| enum の値 | enum の `@doc` にまとめる。値に付けても OpenAPI 3.0 には出ない |
| 成功の応答 | `@returnsDoc` |
| 失敗の応答 | `Common.NotFound<"情報源がない">` のように、返す条件を渡す。`@statusCode` を直接書いた応答は、名前のあるモデルにして `@doc` を付ける |

応答の説明を省くと、TypeSpec が英語の定型文を出力する。

## モデルに `@extension("additionalProperties", false)` を付ける

実装が API スキーマにない項目を返すと、committee が検出する。`...Record<never>` は `additionalProperties: { not: {} }` を出力するので使わない。

## レスポンスの項目は省略可能（`?`）にせず、null を返す項目は `| null` にする

`required` に入り、項目の欠落を committee が検出する。

## リクエストの既定値は TypeSpec に書く

`enabled?: boolean = true` のように書く。backend は OpenAPI の既定値を読まないので、実装が入れる既定値と同じ値にする。
