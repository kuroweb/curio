# PR の自動レビュー

開発・運用担当者向けに、Claude Code による PR の自動レビューの起動条件と準備を解説する。

[claude-code-review.yml](../../../.github/workflows/claude-code-review.yml) で Claude Code による PR レビューを実行する。

| 起動 | 条件 | 対象 |
| --- | --- | --- |
| 自動（1 回） | PR の作成、再オープン、Draft 解除。push（`synchronize`）では動かない。Draft 中は実行しない | 作成者が `dependabot[bot]` の PR |
| 手動 | PR のコメントを `@claude review` で始める。PR の最新 head を checkout してレビューする | 実行者が `kuroweb` |

- 人の PR は自動ではレビューしない。CI が通って修正が固まったら、手動で起動する。
- 修正を push した後の確認も、手動で行う。
- `@claude review` で始まるコメントは [claude.yml](../../../.github/workflows/claude.yml) の汎用応答から除外し、レビューだけが動く。それ以外の `@claude` メンションは、PR のコメント・レビュー・レビューコメントで実行者が `kuroweb` のときに claude.yml が応答する。
- Claude Action の `allowed_bots` でも `dependabot[bot]` を明示的に許可する。
- `kuroweb/ai-manifest` の `gh-pr-review-ci` と `code-reviewing` スキルを runner にインストールし、Opus が PR の説明と差分をレビューする。claude.yml の応答も Opus で動く。
- レビュー結果は `claude[bot]` が PR のコメントと、差分へのインラインコメントに投稿する。同じ PR で次のレビューが始まった場合、実行中のレビューをキャンセルする。
- レビューは、ファイルの編集も commit・push もしない。`--disallowedTools` で禁じている。
- workflow を変える PR（Dependabot が Action の版を上げる PR など）は、自動レビューが飛ばされるので、手動で起動する。
- `issue_comment` の workflow はデフォルトブランチの定義で動く。手動の起動の変更は master へのマージ後に反映される。

事前にリポジトリへ [Claude GitHub App](https://github.com/apps/claude) をインストールする。Action は `github_token` を渡さず、この App のインストールトークンで投稿する。ジョブの `id-token: write` はそのトークン取得に使う。Settings → Secrets and variables → Actions に `CLAUDE_CODE_OAUTH_TOKEN` を登録する。Dependabot が起動した workflow では Actions secrets を参照できないため、Settings → Secrets and variables → Dependabot にも同名のトークンを登録する。
