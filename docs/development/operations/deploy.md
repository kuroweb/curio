# production へのデプロイ

運用担当者向けに、`master` へのマージから自宅の k8s の production に反映されるまでの流れと、手での起動、失敗したときの見方、前の版への戻し方を解説する。

## デプロイの流れ

[cd.yml](../../../.github/workflows/cd.yml) が、`master` への push で動く。

```mermaid
sequenceDiagram
  participant CD as GitHub Actions
  participant Registry as 自宅のレジストリ
  participant K8s as k8s リポジトリ
  participant Argo as Argo CD
  CD->>CD: CI と、変わったイメージの検出
  CD->>Registry: Tailscale 経由でイメージを push
  CD->>K8s: イメージのタグを1つのコミットで更新
  Argo->>K8s: 変更を検出
  Argo->>Argo: マイグレーションの後に反映
```

- 前の push から、本番用のイメージに入るファイルか `Dockerfile.production` が変わったイメージだけを作る。文書、テスト、API スキーマ、開発用の設定だけの変更では、CI だけが動く
- backend のイメージは、api、worker、マイグレーションで共用する
- タグは curio のコミットの SHA（40桁）にする
- デプロイは1つずつ、順番に動く。いまのタグが同じ版か新しい版なら、タグを更新しない

CD が成功するのは、タグの更新までである。クラスタへの反映は [k8s リポジトリの手順](https://github.com/kuroweb/k8s/blob/master/docs/curio.md#リリース)に従って Argo CD で確かめる。

## 準備

Settings → Secrets and variables → Actions に、次の5つを登録する。k8s 側の準備は、[k8s リポジトリの初回の導入](https://github.com/kuroweb/k8s/blob/master/docs/curio.md#初回の導入)に従う。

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
| CD は成功したが、画面に反映されない | [k8s リポジトリの失敗したときの手順](https://github.com/kuroweb/k8s/blob/master/docs/curio.md#リリースが失敗したとき) |

- 一時的な失敗なら、`gh run rerun <run の ID> --repo kuroweb/curio --failed` でやり直す。失敗した変更は次のデプロイに含まれないので、やり直すか、手で起動する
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

4. curio でも原因のコミットを revert する。しないと、次にそのイメージが変わったデプロイで、戻した変更がまた反映される

どちらの方法でも、適用済みのマイグレーションは戻らない。列や表を消した後の版からは、前の版に戻しても動かないことがある。
