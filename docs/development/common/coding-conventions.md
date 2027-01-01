# コーディング規約

backend と frontend のコードを書く開発者と AI エージェント向けに、コンポーネントをまたいで当てはまる名前、コメント、テストの説明文、変更の範囲の決まりを定める。
必ず守る制約は [AGENTS.md](../../../AGENTS.md)、構成の決めごとは [concept.md](../../concept.md) にあり、規約と食い違うときはそちらを優先する。

## 機能の名前

- 機能ごとに英語の名前を1つ決め、backend・frontend・DB・API のどこでも同じ名前を使う。稼働状況は、API が `Curio.Status` と `/api/v1/status`、backend が `Api::V1::StatusController`、frontend が `features/status/` である。
- [BE の内部構成](../../concept.md#beの内部構成) のモジュールに当たる機能は、その表の名前（`source`、`article` など）を使う。

## コメント

- コメントには、コードを読んでも分からない理由（外部仕様の制約、回避策、一見おかしく見える判断の根拠）だけを1行で書く。
- コードの言い換え、経緯や変更履歴、docs や PR 本文にある説明、区切り、使っていないコードのコメントアウトは書かない。

| 書く | 書かない |
| --- | --- |
| `# DATABASE_URL は test でも development の DB を指してしまうので、開発用には使わない。` | `# Initialize the Rails application.`（コードの言い換え） |
| `# Sec-Fetch-Site は HTTPS か localhost でしか送られないので、Origin も見る。` | `# worker は同じイメージを bin/jobs で起動する。`（README にある説明） |

## テストの説明文

- RSpec の `describe`・`context`・`it`・`shared_examples` と、Vitest と Playwright の `describe`・`it`・`test` の説明文は日本語で書く。クラス、モジュール、メソッド、関数、コンポーネント、エンドポイントを指す `describe` は、その名前のまま書く。
- `it`・`test` は振る舞いを「〜こと」で終え、RSpec の `context` は「〜とき」「〜場合」で条件を表す。コード上の識別子や HTTP ステータスはそのまま使ってよい。

## 変更の範囲と可読性

- 変更は最小の範囲にし、可読性を優先するのを目安にする。
