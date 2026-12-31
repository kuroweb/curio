# 情報源

## 概要

- 記事を集める RSS と Atom の URL、記事の一覧の Web ページ、Hacker News の検索の条件のどれかを登録し、定期的に取得して記事を貯める機能。
- 集めた記事は[記事](../article/overview.md)の画面で読む。

## システム構成

```mermaid
flowchart LR
    browser(["ブラウザ"])
    frontend["frontend"]
    api["api"]
    worker["worker"]
    db[("PostgreSQL")]
    proxylist(["プロキシの一覧の提供元"])
    proxy(["外部のプロキシ"])
    sites(["相手サイト"])
    browser -->|"画面を開く"| frontend
    browser -->|"API を呼ぶ"| api
    api -->|"情報源を読み書きし、取得のジョブを入れる"| db
    worker -->|"ジョブを受け取り、情報源・記事・取得の結果を読み書きする"| db
    worker -->|"プロキシの一覧を受け取る"| proxylist
    worker -->|"RSS、Atom、一覧のページ、Hacker News の投稿を取得する"| proxy
    proxy --> sites
```

- ジョブは記事と同じ DB に置く。情報源の変更とジョブの登録を同じトランザクションで確定できる。

## 機能一覧

- [情報源の登録と変更](#情報源の登録と変更)
- [OPML の取り込み](#opml-の取り込み)
- [試し取得](#試し取得)
- [休止と再開](#休止と再開)
- [情報源の削除](#情報源の削除)
- [サイトの除外](#サイトの除外)
- [情報源の取得](#情報源の取得)

## 機能詳細

### 情報源の登録と変更

- 名前、URL、取得間隔、[記事のページも読む](../article/preview.md#記事のページと画像の取得)か、トレンドの情報源か、有効かを入力する。取得間隔は「自動」か、30分から24時間までの固定から選ぶ。
- 取得方法は、RSS・Atom、Web ページ、Hacker News から選ぶ。Web ページは、RSS も API もないサイトで使う。
- Web ページでは、記事の一覧のページの URL と、[記事へのリンクのセレクター](#記事へのリンクのセレクター)を入力する。
- Hacker News では、URL の代わりに、ポイントの下限（1から10000）と、必要なら検索語と、検索語を探す場所を入力する。検索語がなければ、下限を満たすすべての投稿を集める。
- 検索語は、空白で区切るとすべての語を含む投稿、`"` で囲むと語の並び、語の前に `-` を付けるとその語を含まない投稿に絞る。
- 検索語を探す場所は、投稿の題名（はじめの値）か、リンク先の URL から選ぶ。検索語を `twitter.com`、探す場所をリンク先の URL にすると、X のポストへのリンクを集める。Hacker News は `x.com` の URL を `twitter.com` に直して載せるので、`x.com` ではほとんど当たらない。
- 取得方法は、登録したあとに変えられない。
- 「記事のページも読む」は、どの取得方法でも、入れた状態がはじめの値である。
- 「トレンドの情報源」は、話題になってから記事が載るフィードで入れる。外した状態がはじめの値である。入れると、公開から24時間を過ぎた記事も、[紙面の候補](../article/edition.md#候補)になる。[朝の取得の時刻](crawling.md#取得間隔)も変わる。
- URL は http か https に限り、ユーザー名とパスワードを含められない。`#` から後ろは除いて保存する。同じ URL は2つ登録できない。Hacker News では、検索の条件が同じものを2つ登録できない。
- 登録では、URL の先を読み取れるかを確かめない。先に確かめたいときは[試し取得](#試し取得)を使う。
- 登録した情報源は、1分以内に取得のジョブを入れる。

変更は次のように効く。

| 変えた項目 | 動き |
| --- | --- |
| 名前 | 表示だけが変わる |
| URL、記事へのリンクのセレクター、検索語、検索語を探す場所、ポイントの下限 | 取得の状況を消し、有効なら1分以内に取り直す。前の設定で集めた記事は残る。前の設定で取得している途中なら、その記事は保存しない |
| 取得間隔 | 最後の成功から数えて、[次回の予定](crawling.md#取得間隔)を決め直す。まだ成功していないときと、失敗が続いているときは、次の取得のあとから使う |
| 記事のページも読む | 外すと、まだ読んでいない記事のページを読まない。[X のポスト](../article/preview.md#x-のポスト)は、外しても読む。RSS が示す画像は取る。入れると、公開から7日以内で、取得した応答に画像がない記事のページから読み始める |
| トレンドの情報源 | 次に候補を選ぶときから使う。前に見つけた記事にも当てはめる。朝の取得の時刻は、次の取得のあとの予定から変わる |

#### 記事へのリンクのセレクター

一覧のページで、記事へのリンク（`a` 要素）だけに当てはまる [CSS セレクター](https://developer.mozilla.org/ja/docs/Web/CSS/Guides/Selectors)を200文字以内で書く。

| 例 | 当てはまるリンク |
| --- | --- |
| `main li a:has(h3)` | 本文の箇条書きにある、見出しを含むリンク。同じ項目にある分類へのリンクを除ける |
| `main li:has(time) a` | 日付のある項目のリンク |
| `main a[href^="/news/"]` | URL が `/news/` で始まるリンク |

- `class` は、サイトの作り直しで変わりやすい。要素の名前と並びで書けるなら、そのほうが長く使える。
- 書き方の誤りは登録のときに断る。当てはまるリンクがあるかは、[試し取得](#試し取得)で確かめる。

### OPML の取り込み

- ほかの RSS リーダーから書き出した [OPML](https://opml.org/spec2.opml) ファイルを選ぶと、書かれた RSS と Atom のフィードを、まとめて情報源として登録する。
- フィードは1件ずつ、[情報源の登録](#情報源の登録と変更)と同じ決まりで確かめて登録する。名前と URL のほかは、登録の画面のはじめの値にする。
- フォルダの入れ子は、フィードを取り出すためにたどるだけで、分け方は残さない。
- 次のフィードは飛ばし、残りを登録する。登録した件数、飛ばした件数、飛ばしたフィードごとの理由を画面に出す。
  - URL が登録済みか、ファイルの中で重なっている。登録済みの情報源の名前や設定は変えない
  - 名前か URL が、登録の決まりに合わない
  - RSS と Atom でない種類が書かれている
- 途中で止まっても、登録した分は残る。同じファイルをもう一度取り込むと、残りだけを登録する。
- ファイルは UTF-8 で、500KB、300件までにする。超えたとき、書式が壊れているとき、フィードがないときは、1件も登録しない。
- 500KB にするのは、JSON にして送ると最大で約2倍に増え、開発環境の nginx と本番の Ingress が受け取る本文の、既定の上限の1MB に収めるためである。
- 外部から受け取る XML なので、ほかのファイルの読み込みや、文字列を大量に増やす指定を書ける文書型宣言（DOCTYPE）があれば、解析せずに断る。
- まとめて登録した情報源は、どれも1分以内に取得のジョブが入る。worker はジョブを入れた順に動かすので、件数が多いと、取得が終わるまで、ほかのジョブも遅れる。

### 試し取得

- 「試しに取得する」を押すと、入力中の URL を worker が取得し、読み取れた件数と、先頭20件までの題名を表示する。記事が0件なら、見つからなかったと表示する。情報源と記事は保存しない。
- 画面は、結果が出るまで繰り返し問い合わせる。90秒待っても終わらなければ、worker を確かめるよう案内する。
- 取得の仕方と制限は、[定期的な取得](crawling.md#相手サイトからの取得)と同じである。同じ相手サイトへの接続を30秒より長く待つときは、待たずに失敗とし、何分後に試せばよいかを示す。
- 結果は1日を過ぎると消える。

### 休止と再開

- 休止すると取得を止める。集めた記事は残り、記事の画面でも読める。
- 再開すると、休止前の次回の予定に戻る。予定の時刻を過ぎていれば、1分以内に取得する。

### 情報源の削除

- 削除の前に、一緒に消える記事と残る記事の件数を示して確認する。消える記事に「あとで読む」に入れた記事があれば、その件数も示す。取り消せない。
- その情報源だけから集めた記事を、本文、冒頭の文章、[要点](../article/digest.md)、[タグ](../article/tag.md)、サムネイル、[検索用のテキスト](../article/overview.md#言葉で探す)、反応、紙面の候補にした記録と一緒に消す。ほかの情報源にも載った記事は残す。
- [タブ](../article/tab.md)の中身からも外れる。タブは残る。
- 消える記事には、[「あとで読む」](../article/overview.md#あとで読む)に取っておいた記事も含む。元のページの URL と情報源の名前は、記事が載った情報源の記録から出すので、情報源なしでは残せない。API は、消える記事のうち取っておいた記事の件数も返す。残したいときは[休止](#休止と再開)を使う。
- 取得した応答と取得の履歴も消す。
- 記事の識別子も残さないので、同じ情報源を登録し直すと、相手サイトがまだ配っている記事が未読で戻る。
- 削除の間は、記事の表全体への書き込みを止める。記事の保存や別の情報源の削除と重なっても、デッドロックや消し残しを起こさないためである。

### サイトの除外

- ドメインを登録すると、そのサイトの記事を、どの情報源に載っても取り込まない。本文を取得できないサイトの記事を出さないために使う。
- ドメインは、サブドメインも含めて当てはめる。`nytimes.com` を登録すると `www.nytimes.com` の記事も除外し、`notnytimes.com` の記事は除外しない。
- 当てはめるのは、[束ねるときに揃えた](crawling.md#記事の保存)記事の URL である。情報源として登録した URL、リダイレクト先、URL のない記事には当てはめない。
- 入力は、ドメインでも URL でも受ける。URL はホスト名だけを使い、小文字にして、先頭の `www.` と末尾の `.` を除く。同じドメインは2つ登録できない。
- X のポストの URL は `x.com` に揃えて保存しているので、`twitter.com` は `x.com` として登録する。
- 登録の前に、消える記事の件数を示して確認する。「あとで読む」に入れた記事が消えるなら、その件数も示す。
- 登録すると、すでにあるそのサイトの記事を、[情報源の削除](#情報源の削除)と同じものと一緒に消す。ほかの情報源にも載った記事と、「あとで読む」に取っておいた記事も消す。取得と重なっても消し残さないよう、消す間は記事の表全体への書き込みを止め、取得はそのあとに除外するサイトの一覧を読む。
- 除外を外すと、次の取得から、相手サイトがまだ配っている記事をまた取り込む。応答が変わっていなくても読み取るよう、すべての情報源の `ETag`、`Last-Modified`、本文のハッシュを消す。消した記事の既読や反応は戻らない。
- [試し取得](#試し取得)の件数と題名には、除外するサイトの記事も含む。
- 失敗が続いたサイトを、自動では除外しない。一時的な障害でも記事が消え、気づかないまま減るためである。

登録しやすいように、[記事のページを読めずにあきらめた](../article/preview.md#記事のページと画像の取得)記事があるサイトを、件数の多い順に同じ画面に出す。Togetter の続きのページだけを読めなかった記事は数えない。

### 情報源の取得

登録した情報源を、worker が予定の時刻にプロキシを通して取得し、記事を保存する。取得の状況は、情報源の画面に表示する。詳しくは[情報源の取得](crawling.md)にある。

- [取得の予定](crawling.md#取得の予定)
- [相手サイトからの取得](crawling.md#相手サイトからの取得)
- [プロキシ](crawling.md#プロキシ)
- [記事の保存](crawling.md#記事の保存)
- [失敗したとき](crawling.md#失敗したとき)
- [取得の状況の表示](crawling.md#取得の状況の表示)

## 画面一覧

| 画面 | パス | 役割 |
| --- | --- | --- |
| 情報源 | `/source` | 情報源を登録した順に並べ、取得の状況を見る。情報源ごとのメニューから、今すぐ取得、休止、再開、変更、削除をする。除外するサイトを登録し、外す |
| 情報源の登録 | `/source/new` | 情報源を登録する。試しに取得する |
| OPML の取り込み | `/source/import` | OPML ファイルを選んで情報源をまとめて登録し、飛ばしたフィードと理由を見る |
| 情報源の変更 | `/source/<id>` | 情報源の設定を変える。試しに取得する |

## 画面遷移図

```mermaid
flowchart LR
    navigation(["ナビゲーション"])
    today(["今日・すべての記事"])
    list["情報源"]
    new["情報源の登録"]
    import["OPML の取り込み"]
    edit["情報源の変更"]
    navigation -->|"「情報源」。スマートフォンでは「その他」の中"| list
    today -->|"情報源がないとき「情報源を登録する」"| new
    today -->|"記事がないとき「情報源の取得の状況を見る」"| list
    list -->|"「情報源を登録する」"| new
    list -->|"「変更」"| edit
    new -->|"「登録する」「キャンセル」"| list
    new -->|"「OPML から取り込む」"| import
    import -->|"「情報源の一覧へ」"| list
    edit -->|"「変更する」「キャンセル」"| list
```

- ナビゲーションは、どの画面にも表示する。PC では左、スマートフォンでは下に置く。

## API一覧

| API | 役割 |
| --- | --- |
| [`GET /api/v1/source/sources`](../../development/api/schema/README.md#get-apiv1sourcesources) | 情報源の画面と、「すべての記事」の絞り込みと「タブの編集」の選択肢で、一覧を読む |
| [`POST /api/v1/source/sources`](../../development/api/schema/README.md#post-apiv1sourcesources) | 情報源を登録する |
| [`GET /api/v1/source/sources/{id}`](../../development/api/schema/README.md#get-apiv1sourcesourcesid) | 情報源の変更の画面で、いまの設定を読む |
| [`PATCH /api/v1/source/sources/{id}`](../../development/api/schema/README.md#patch-apiv1sourcesourcesid) | 情報源の設定を変える。休止と再開にも使う |
| [`DELETE /api/v1/source/sources/{id}`](../../development/api/schema/README.md#delete-apiv1sourcesourcesid) | 情報源を削除する |
| [`GET /api/v1/source/sources/{id}/deletion_preview`](../../development/api/schema/README.md#get-apiv1sourcesourcesiddeletion_preview) | 削除の確認で、消える記事、そのうち「あとで読む」に取っておいた記事、残る記事の件数を読む |
| [`POST /api/v1/source/sources/{id}/fetch`](../../development/api/schema/README.md#post-apiv1sourcesourcesidfetch) | 「今すぐ取得」で、取得のジョブを入れる |
| [`POST /api/v1/source/opml_imports`](../../development/api/schema/README.md#post-apiv1sourceopml_imports) | OPML ファイルのフィードを、まとめて登録する |
| [`POST /api/v1/source/trial_fetches`](../../development/api/schema/README.md#post-apiv1sourcetrial_fetches) | 試し取得のジョブを入れる |
| [`GET /api/v1/source/trial_fetches/{id}`](../../development/api/schema/README.md#get-apiv1sourcetrial_fetchesid) | 試し取得の結果を読む |
| [`GET /api/v1/source/excluded_sites`](../../development/api/schema/README.md#get-apiv1sourceexcluded_sites) | 除外するサイトの一覧を読む |
| [`POST /api/v1/source/excluded_sites`](../../development/api/schema/README.md#post-apiv1sourceexcluded_sites) | 除外するサイトを登録し、すでにある記事を消す |
| [`DELETE /api/v1/source/excluded_sites/{id}`](../../development/api/schema/README.md#delete-apiv1sourceexcluded_sitesid) | 除外を外す |
| [`GET /api/v1/source/excluded_sites/deletion_preview`](../../development/api/schema/README.md#get-apiv1sourceexcluded_sitesdeletion_preview) | 登録の確認で、登録するドメインと、消える記事の件数を読む |
| [`GET /api/v1/source/unreadable_sites`](../../development/api/schema/README.md#get-apiv1sourceunreadable_sites) | 記事のページを読めなかったサイトと、その件数を読む |

## テーブル一覧

| テーブル | 役割 |
| --- | --- |
| [`sources`](../../development/database/schema/public.sources.md) | 情報源の設定と、いまの取得の状況を持つ |
| [`sites`](../../development/database/schema/public.sites.md) | 相手サイトに次に接続してよい時刻を持つ。取得と試し取得のほか、記事のページと画像の取得が読み書きする |
| [`fetch_results`](../../development/database/schema/public.fetch_results.md) | 取得した応答を残す。画面には出さない |
| [`fetch_histories`](../../development/database/schema/public.fetch_histories.md) | 取得の1回ごとの結果を残す。画面には出さない |
| [`trial_fetches`](../../development/database/schema/public.trial_fetches.md) | 試し取得の結果を持つ |
| [`excluded_sites`](../../development/database/schema/public.excluded_sites.md) | 除外するサイトのドメインを持つ。取得が読む |
| [`entries`](../../development/database/schema/public.entries.md) | どの情報源にどの記事が載ったかを持つ。取得が書き、記事の画面も読む |

取得が保存する記事のテーブルは、[記事のテーブル一覧](../article/overview.md#テーブル一覧)にある。

```mermaid
erDiagram
  sources {
    bigint id PK
    text url
  }
  sites {
    bigint id PK
    string host
  }
  fetch_results {
    bigint id PK
    bigint source_id FK
  }
  fetch_histories {
    bigint id PK
    bigint source_id FK
  }
  trial_fetches {
    bigint id PK
    text url
  }
  excluded_sites {
    bigint id PK
    string domain
  }
  entries {
    bigint id PK
    bigint source_id FK
    bigint article_id FK
  }
  articles {
    bigint id PK
  }
  sources ||--o{ fetch_results : "has many"
  sources ||--o{ fetch_histories : "has many"
  sources ||--o{ entries : "has many"
  articles ||--o{ entries : "has many"
  excluded_sites |o..o{ articles : "外部キーのない、URL のホスト名での対応。登録すると記事は消える"
  sites |o..o{ sources : "外部キーのない、URL のホスト名での対応"
  sites |o..o{ trial_fetches : "外部キーのない、URL のホスト名での対応"
```
