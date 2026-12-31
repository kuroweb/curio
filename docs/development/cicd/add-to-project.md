# Issue の GitHub Projects への追加

開発・運用担当者向けに、Issue を GitHub Projects へ自動で追加するワークフローの起動条件と準備を解説する。

[add-to-project.yml](../../../.github/workflows/add-to-project.yml) が、Issue の作成と再オープンで動き、オーナーの [GitHub Projects](https://github.com/users/kuroweb/projects/4) に追加する。

- ラベルでは絞り込まず、すべての Issue を追加する。
- PR は、紐付いた Issue のカードに出るので追加しない。
- 無料プランでは、GitHub Projects の組み込みの自動追加が1リポジトリ分しか使えないので、GitHub 公式の Action の [actions/add-to-project](https://github.com/actions/add-to-project) を使う。

## 準備

Settings → Secrets and variables → Actions に、`ADD_TO_PROJECT_PAT` を登録する。値は、`project` スコープを付けた classic の personal access token にする。登録していないか、期限が切れていると、ワークフローが失敗し、Issue は追加されない。
