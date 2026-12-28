# production へのデプロイ

運用担当者向けに、`master` へのマージから自宅の k8s の production に反映されるまでの流れと、production の状態の見方、手での起動、失敗したときの見方、前の版への戻し方を解説する。

## デプロイの流れ

[cd.yml](../../../.github/workflows/cd.yml) が、`master` への push で動く。

```mermaid
sequenceDiagram
  participant CD as GitHub Actions
  participant Registry as 自宅のレジストリ
  participant K8s as k8s リポジトリ
  participant Argo as Argo CD
  K8s->>CD: いまのタグを読む
  CD->>CD: CI と、いまのタグから変わったイメージの検出
  CD->>Registry: Tailscale 経由でイメージを push
  CD->>K8s: イメージのタグを1つのコミットで更新
  Argo->>K8s: 変更を検出
  Argo->>Argo: マイグレーションの後に反映
```

- k8s リポジトリにあるいまのタグの版から、本番用のイメージに入るファイルか `Dockerfile.production` が変わったイメージだけを作る。失敗した CD の変更は、次の push の CD に含まれる。いまのタグの版と比べられないときは、イメージを作る。文書、テスト、API スキーマ、開発用の設定だけの変更では、CI だけが動く
- backend のイメージは、api、worker、マイグレーションで共用する
- タグは curio のコミットの SHA（40桁）にする
- デプロイは1つずつ、順番に動く。いまのタグが同じ版か新しい版なら、タグを更新しない

CD が成功するのは、タグの更新までである。クラスタへの反映は、[production の状態](#production-の状態を見る)で確かめる。反映の順番は [infra リポジトリのリリースの流れ](https://github.com/kuroweb/infra/blob/master/docs/setup/curio.md#リリースの流れ)にある。

## production の状態を見る

リリースの確認と不具合の調査では、次の MCP で production を直接見る。MCP では参照だけができ、変更はできない。画面と API の応答は、[Ingress へ直接つないで見る](#画面と-api-の応答を見る)。MCP の登録の仕方と見られる範囲は、[infra リポジトリの MCP サーバーの構築手順](https://github.com/kuroweb/infra/blob/master/docs/setup/ai-viewers.md)にある。

| MCP | 見るもの | 文書 |
| --- | --- | --- |
| `ai-k8s-viewer` | Pod、直前のログ、Event、Argo CD の同期状態 | [ai-k8s-viewer](https://github.com/kuroweb/infra/blob/master/docs/setup/ai-viewers.md#ai-k8s-viewer) |
| `ai-logs-viewer` | VictoriaLogs にある過去のログ | [ai-logs-viewer](https://github.com/kuroweb/infra/blob/master/docs/setup/ai-viewers.md#ai-logs-viewer) |
| `ai-db-viewer` | DB の中身。SELECT だけで、1クエリ10秒、1,000行まで | [ai-db-viewer](https://github.com/kuroweb/infra/blob/master/docs/setup/ai-viewers.md#ai-db-viewer) |

Application は namespace `argocd` の `curio-production`、ほかはすべて namespace `curio-production` にある。名前とラベルの正本は [k8s リポジトリのマニフェスト](https://github.com/kuroweb/k8s/tree/master/manifests/curio/production)なので、見つからないときはそちらを確かめる。

| 対象 | 名前 | Pod のラベル |
| --- | --- | --- |
| api | Deployment `api-deployment` | `server=api` |
| worker | Deployment `worker-deployment` | `server=worker` |
| frontend | Deployment `frontend-deployment` | `server=frontend` |
| DB | Deployment `db-deployment` | `server=db` |
| マイグレーション | Job `backend-migrate-<backend のタグ>`。前のリリースの Job は消える | `server=backend-migrate` |

### リリースが反映されたか確かめる

1. Application の `Revision` が、CD がタグを更新した k8s リポジトリのコミットかそれより新しく、`Synced` と `Healthy` になっている。Argo CD が変更に気づくまでは、前のリリースのまま `Synced` と `Healthy` が出るので、`Revision` も見る
2. Job `backend-migrate-<backend のタグ>` が `Complete` になっている
3. CD が作ったイメージの Deployment で、イメージのタグがデプロイした curio の SHA になり、Pod がすべて Ready になっている。作らなかったイメージのタグは、前の SHA のまま変わらない

### 画面と API の応答を見る

開発マシンから、Cloudflare Access を通らずに Ingress へ直接つなぐ。使ってよい範囲は[構想](../../concept.md#外からの使い方と守り)で決めている。

**この経路には認証がなく、画面での変更の操作がそのまま production に反映される。** [Orca のワーカー](../../GLOSSARY.md#エージェント)は GET だけを送り、登録、削除、既読、保存などの変更はしない。変更は[コーディネーター](../../GLOSSARY.md#エージェント)だけが行う。

1. **前提**: 自宅ネットワークか Tailscale につながった開発マシンで行う
2. `ai-k8s-viewer` で namespace `curio-production` の Ingress を見て、ホスト名と IP を調べる
3. API の応答は、`curl` の `--resolve` でホスト名を向けて読む

   ```bash
   curl --resolve <host>:443:<ingress-ip> https://<host>/api/v1/source/sources
   ```

4. 画面は、確認用に別に起動した Chromium に `--host-resolver-rules="MAP <host> <ingress-ip>"` を付けて開く。記事の画面は開くだけで既読になるので、Orca のワーカーは、GET 以外の要求をブラウザで止めてから開く

端末の `hosts` は変えない。ふだんのブラウザまで Access を通らなくなるためである。調べたホスト名と IP は、リポジトリや PR に書かない。

### 不具合を調べる

| 調べること | 見るもの |
| --- | --- |
| Pod が起動しない、再起動を繰り返す | Pod の状態と再起動の回数、`type=Warning` の Event、再起動する直前のログ（`ai-k8s-viewer` の `pods_log` の `previous`） |
| マイグレーションが失敗した | `server=backend-migrate` の Pod のログ |
| 過去のエラー、消えた Pod のログ | `ai-logs-viewer`。[LogsQL](https://github.com/kuroweb/infra/blob/master/docs/operations/logging-search.md#logsql) の `k8s_namespace_name:="curio-production"` で絞る。コンテナの名前は、ラベル `server` の値と同じ |
| 保存されたデータがおかしい | `ai-db-viewer` の `execute_sql_curio`。テーブルの定義は[テーブル定義の一覧](../database/schema/README.md) |

ログの項目は[本番用のイメージ](production-image.md#ログ)にある。

## 準備

Settings → Secrets and variables → Actions に、次の5つを登録する。k8s 側の準備は、[infra リポジトリの curio の構築手順](https://github.com/kuroweb/infra/blob/master/docs/setup/curio.md)に従う。

| 名前 | 内容 |
| --- | --- |
| `TAILSCALE_OAUTH_CLIENT_ID`、`TAILSCALE_OAUTH_CLIENT_SECRET` | `tag:ci` を付けた端末を足せる、Tailscale の OAuth クライアント |
| `K8S_DEPLOY_KEY` | k8s リポジトリに書き込める deploy key の秘密鍵 |
| `GIT_COMMIT_USER`、`GIT_COMMIT_EMAIL` | タグを更新するコミットの作者。k8s リポジトリは公開なので、noreply のアドレスにする |

## 手で起動する

初回と、両方のイメージを作り直したいときは、手で起動する。`master` の最新のコミットから、変更の有無によらず両方のイメージをデプロイする。

```bash
gh workflow run cd.yml --repo kuroweb/curio --ref master
```

`master` 以外を指定すると、CI だけが動き、デプロイしない。

## 失敗したとき

```bash
gh run list --repo kuroweb/curio --workflow cd.yml
gh run view <run の ID> --repo kuroweb/curio --log-failed
```

| 失敗した場所 | 確かめること |
| --- | --- |
| `ci` | テストか lint の失敗。直してマージする |
| `tailscale/github-action` | Tailscale の OAuth クライアントの期限と、`tag:ci` の権限 |
| `Build and push images` | ビルドのエラーか、レジストリへの接続。接続なら、レジストリと自宅側の Tailscale が動いているか |
| `webfactory/ssh-agent`、`Update image tags` | `K8S_DEPLOY_KEY` の登録と書き込みの権限、`GIT_COMMIT_USER` と `GIT_COMMIT_EMAIL` の登録。k8s リポジトリへの push の競合は、5回まで自動でやり直す |
| CD は成功したが、画面に反映されない | [反映の確認](#リリースが反映されたか確かめる)で止まっている所を探し、[不具合の調べ方](#不具合を調べる)で原因を見る。Sync のやり直しは [infra リポジトリの復旧手順](https://github.com/kuroweb/infra/blob/master/docs/operations/curio-release-recovery.md#3-sync-し直す)に従う |

- 一時的な失敗なら、`gh run rerun <run の ID> --repo kuroweb/curio --failed` でやり直す。次の push を待たずに反映したいときも、やり直すか、手で起動する
- **やり直すときに、デバッグログを有効にしない。** ログは公開されていて、Tailscale の端末名と IP が出る

## 前の版に戻す

curio で原因のコミットを revert してマージする。CI とビルドを待てないときは、先に k8s リポジトリのタグを戻す。

1. **確認**: 動いているか待っている CD がないことを、`gh run list` で確かめる。後から終わった CD が、戻したタグを上書きするためである
2. 戻す先のタグを、k8s リポジトリの履歴で調べる。タグはイメージごとに違うことがある

   ```bash
   git log -p -- manifests/curio/production/kustomization.yaml
   ```

3. k8s リポジトリの `manifests/curio` で、戻すイメージのタグを書き換える。frontend は `IMAGE=curio-frontend` にする

   ```bash
   git pull
   make update-image ENV=production IMAGE=curio-backend tag_suffix=<戻す先の SHA>
   make commit
   make push
   ```

4. curio でも原因のコミットを revert し、ほかの変更より先にマージする。しないと、次の push の CD で、戻した変更がまた反映される

どちらの方法でも、適用済みのマイグレーションは戻らない。列や表を消した後の版からは、前の版に戻しても動かないことがある。
