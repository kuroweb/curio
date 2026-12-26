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

backend のイメージは、役割ごとに次のコマンドで動かす。

| 役割 | コマンド |
| --- | --- |
| api | 指定しない（イメージの既定） |
| worker | `bin/jobs` |
| マイグレーション | `bin/rails db:migrate` |

- api と worker は、未適用のマイグレーションがあると起動せずに終了する。先にマイグレーションを適用する
- 入口のプロキシは、`Host` を変えずに渡し、`X-Forwarded-Proto` を付ける。TLS を終端するのに付けないと、`Origin` が一致せず変更の要求が拒否される（[判定の条件](../backend/request-protection.md#判定の条件)）
- 死活確認は `/up` で行う。`Host` ヘッダーに `APP_HOST` を指定する
