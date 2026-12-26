# API の定義ルール

API を追加・変更する開発者と AI エージェント向けに、TypeSpec で API を定義するときの決まりを定める。

## 機能ごとにファイルと namespace を分ける

機能のモデルとエンドポイントは `<機能>.tsp` に書き、namespace は `Curio.<機能>` にする。機能をまたぐモデルは `common.tsp`（`Curio.Common`）に置く。パスは `/api/v1/` で始める。

## `@doc` には、型とデコレーターから読み取れない意味だけを書く

| 書く | 書かない |
| --- | --- |
| 値の意味、単位、null の意味、選択肢の意味、並び、デコレーターで表せない制約（要素ごとの長さ、項目どうしの条件）、保存するときの変換 | 型、必須か、デコレーターで書いた制約、TypeSpec に書いた既定値、使われ方（画面）、経緯 |

## モデルに `@extension("additionalProperties", false)` を付ける

実装が API スキーマにない項目を返すと、committee が検出する。`...Record<never>` は `additionalProperties: { not: {} }` を出力するので使わない。

## レスポンスの項目は省略可能（`?`）にせず、null を返す項目は `| null` にする

`required` に入り、項目の欠落を committee が検出する。

## リクエストの既定値は TypeSpec に書く

`enabled?: boolean = true` のように書く。backend は OpenAPI の既定値を読まないので、実装が入れる既定値と同じ値にする。
