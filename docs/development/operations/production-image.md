# 本番用のイメージ

運用担当者向けに、api、worker、frontend の本番用のイメージの作り方と、動かすときの設定を解説する。

## イメージを作る

```bash
just build-production-image backend
just build-production-image frontend
```

`curio-backend:production` と `curio-frontend:production` ができる。

## 動かすときの設定

どちらも UID 1000 で動き、3000 番で待ち受ける。frontend に設定は要らない。backend には次の環境変数を渡す。

| 環境変数 | 内容 |
| --- | --- |
| `APP_HOST` | 許可する Host の名前。1つだけ |
| `DATABASE_URL` | PostgreSQL の接続先 |
| `SECRET_KEY_BASE` | Rails の秘密鍵。`openssl rand -hex 64` で作る |
| `DYNAMIC_PROXY_LIST_URL` | プロキシの一覧の URL（[形式](../../../README.md#プロキシを設定する)）。接続情報を含むので、worker にだけ渡し、秘密情報として扱う。ないと取得がすべて失敗する |
| `CLAUDE_CODE_OAUTH_TOKEN` | 紙面、記事の要点、日本語訳、詳しい要点を書く LLM のトークン（[発行の手順](../../../README.md#llm-を設定する)）。worker にだけ渡し、秘密情報として扱う。ないと、どれも書かない。有効期間は1年 |
| `EDITION_FIELDS` | 任意。紙面の重要度を判断する分野（[書き方](../../../README.md#llm-を設定する)、[画面の指定との優先順位](../../features/article/edition.md#重視する分野)）。使うのは worker で、api にも同じ値を渡すと、画面に出る。api に渡さなくても、紙面には効く |

backend のイメージは、役割ごとに次のコマンドで動かす。

| 役割 | コマンド |
| --- | --- |
| api | 指定しない（イメージの既定） |
| worker | `bin/jobs` |
| マイグレーション | `bin/rails db:migrate` |

- api と worker は、未適用のマイグレーションがあると起動せずに終了する。先にマイグレーションを適用する
- 入口のプロキシは、`Host` を変えずに渡し、`X-Forwarded-Proto` を付ける。TLS を終端するのに付けないと、`Origin` が一致せず変更の要求が拒否される（[判定の条件](../backend/request-protection.md#判定の条件)）
- 死活確認は `/up` で行う。`Host` ヘッダーに `APP_HOST` を指定する

worker は、画像を縮小するとき、`vipsthumbnail` などを1つずつ別のプロセスで動かす。worker 自身のほかに、画像の画素数の上限（2,000万画素）で最大約140MiB のメモリを使う。

紙面を組む間と、日本語訳、詳しい要点、記事の要点を書く間は、worker が Claude Code を別のプロセスで動かす。画像の縮小とは別に、1つにつき約160MB のメモリを使い、終わると空く。同時に動くのは多くて3つで、日本語訳か詳しい要点のどちらかと、記事の要点と、紙面の手動の組み直しが重なったときである。書き込むのは一時フォルダだけである。

紙面、日本語訳、詳しい要点、記事の要点を書くには、worker から `api.anthropic.com` と、トークンの確認に使う `platform.claude.com` の443番への通信が要る。プロキシは通さない。

Claude Code は、署名を確かめる apt のリポジトリから、版を決めて入れている。自分では更新しないので、上げるときは、開発用と本番用の `Dockerfile` の版を同じ値に書き換える。

## ログ

backend は、標準出力に1行1件の JSON を出す。Puma の通信のエラーだけは、同じ形で標準エラー出力に出す。frontend のログは JSON にしていない。

| 項目 | 内容 | 出るログ |
| --- | --- | --- |
| `time`、`level`、`msg` | 時刻（UTC）、レベル（`info`・`warn`・`error`・`fatal`）、文言 | すべて |
| `request_id` | 要求の ID。応答の `X-Request-Id` と同じ値 | 要求の処理中に出たもの |
| `method`、`path`、`status` | 要求の内容と応答のステータス。`path` に query は入らない | 要求 |
| `job`、`job_id` | ジョブのクラスと ID。登録し直しても ID は変わらない | ジョブの処理中に出たもの |
| `queue`、`queue_job_id` | キューの名前と、`solid_queue_jobs` の ID。`queue_job_id` は Solid Queue のログにも出る | ジョブ、Solid Queue |
| `result` | `succeeded`、`retried`（あとで動くように登録し直した）、`discarded`（対象が消えていて捨てた）、`failed` | ジョブ |
| `duration_ms` | 所要時間（ミリ秒） | 要求、ジョブ、Solid Queue |
| `error`、`error_msg`、`trace` | 例外のクラス、文言の1行目、呼び出し元の行（最大10行） | 例外が起きたもの |

```text
{"time":"2026-01-01T00:00:00.000Z","level":"info","request_id":"<ID>","msg":"GET /api/v1/status 200","method":"GET","path":"/api/v1/status","status":200,"duration_ms":4.2}
{"time":"2026-01-01T00:00:00.000Z","level":"info","job":"HeartbeatJob","job_id":"<ID>","msg":"HeartbeatJob succeeded","queue":"default","queue_job_id":1,"result":"succeeded","duration_ms":12.3}
```

- 要求は、処理が終わったときに1行だけ出す。500番台は `error`、ほかは `info` にする。`/up` は失敗したときだけ出す
- 許可していない Host の要求は、要求の行の代わりに `Blocked hosts` の文言を `error` で出す
- 失敗したジョブは、ジョブの行のほかに、Solid Queue の `Error in thread` の行にも同じ例外が出る
- 相手サイトとプロキシの失敗は、ジョブとしては `succeeded` になる。理由は、情報源の取得なら情報源の画面で、記事のページと画像なら `記事のページを読めませんでした` か `サムネイルを作れませんでした` で始まる行で確かめる。行には記事の ID が入る
- 記事のページと画像の失敗のうち、HTTP 401・403・404、HTML でないリンク先、使えない画像は `info`、時間切れ、プロキシの失敗、ほかのエラーは `warn` で出す。相手サイトが断っただけの記事で、本当の異常が埋もれないようにするためである
- 本文の画像の大きさを調べられなかったときは、`本文の画像の大きさを調べられませんでした` で始まる `info` の行を出す。大きさが分からなくても画像は出るので、`warn` にはしない。理由は `article_images` にも残す
- 同じ情報源で、最後に試した10件が続けて失敗していたら、`情報源「<名前>」` で始まる `warn` の行を1行出す。その情報源の取得で新しい記事があるたびに確かめる
- 紙面作りの失敗も、ジョブとしては `succeeded` になる。理由は、`紙面を組めませんでした` で始まる `warn` の行か、`llm_calls` の `error` で確かめる。その日をあきらめたときは、`紙面をあきらめました` を含む `error` の行を1回出す
- 記事の要点を書けなかったときも、ジョブとしては `succeeded` になる。理由は、`記事の要点を書けませんでした` で始まる `warn` の行か、`llm_calls` の `error` で確かめる。一部の記事だけ使えなかったときは、`要点を使えなかった記事があります` で始まる `warn` の行に、記事の ID を出す
- 新しい分野を探せなかったときも、ジョブとしては `succeeded` になる。理由は、`新しい分野を探せませんでした` で始まる `warn` の行か、`llm_calls` の `error` で確かめる
- query、本文、Cookie、認証のヘッダー、ジョブの引数は出さない。文言の中の URL は、認証情報と、query から後ろを `[FILTERED]` に置き換える。400番台の例外は、文言に本文の一部が入ることがあるので、クラスと呼び出し元の行だけを出す
- 本文と SQL の値が出る `debug` には変えられないよう、レベルは `info` に固定している
- マイグレーションの進み具合と、起動に失敗したときの例外は、JSON にならない

## 止める

SIGTERM を送って止める。待ち受けは送った直後に閉じるので、入口のプロキシから外してから送る。

| 役割 | 止まり方 | 終了コード |
| --- | --- | --- |
| api | 新しい接続を断り、処理中の要求をすべて返してから止まる。待つ時間に上限はない | 143 |
| worker | 新しいジョブを取らず、実行中のジョブを5秒待つ。終わらなければ打ち切って待ち行列に戻し、次に起動した worker が最初からやり直す | 0 |

- SIGTERM から強制終了までの猶予は、どちらも30秒にする。worker は、ジョブを打ち切っても10秒以内に止まる
- 取得の途中で打ち切ると、相手サイトの使用中の期限（1分）が残るので、やり直しはその後になる
- worker を SIGKILL で止めると、実行中のジョブは待ち行列に戻らず、5〜10分後に失敗として記録される。定期の取得は、次回の予定で動く
