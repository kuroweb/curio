# 他サイトからの操作への守り

API を実装・確認する開発者と AI エージェント向けに、他サイトからの要求を拒否する処理の場所、判定の条件、`curl` での試し方を解説する。
守りの方針と理由は [concept.md の「外からの使い方と守り」](../../concept.md#外からの使い方と守り) にある。

## 判定の条件

どちらの判定も、拒否するときは 403 を返す。

| 見るもの | 通す条件 | 実装 |
| --- | --- | --- |
| Host | `APP_HOST` と同じ名前。開発環境では `localhost` なので、`127.0.0.1` で開いた画面からの API の要求も拒否する | [application.rb](../../../volumes/backend/config/application.rb) の `config.hosts` |
| `Sec-Fetch-Site` と `Origin` | GET、HEAD、OPTIONS は見ずに通す。それ以外は、どちらかがあり、あるものがすべて同じオリジンを示すときだけ通す | [cross_site_request_guard.rb](../../../volumes/backend/lib/cross_site_request_guard.rb) の `CrossSiteRequestGuard` |

`Sec-Fetch-Site` は `same-origin` のとき、`Origin` はスキーム、ホスト、ポートがすべて要求先と一致するときに、同じオリジンとみなす。
`CrossSiteRequestGuard` が拒否したときの本文は `{"error":"cross_site_request"}` になる。

## curl で変更の API を試す

`curl` は `Origin` を付けないので、そのままでは拒否される。ブラウザは変更の要求に必ず `Origin` を付けるので、両方ない要求は画面からの操作ではないとみなすためである。
`-H 'Origin: http://localhost:8480'` を付けて実行する。ポートは `just url` で確かめる。
