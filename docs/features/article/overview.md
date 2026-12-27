# 記事

## 概要

- [情報源](../source/overview.md)から集めた記事を読む機能。
- 「今日」に、LLM が重要度を判断して組んだ[紙面](edition.md)を出す。紙面がないときは、1日に読む分を新着順から最大20件に絞って出す。残りは「すべての記事」で読む。
- 一覧には、中身の見当がつくように、[冒頭の文章とサムネイル](preview.md)も出す。本文の全体は画面に出さず、記事を押して元のページを開いて読む。

## システム構成

```mermaid
flowchart LR
    browser(["ブラウザ"])
    frontend["frontend"]
    api["api"]
    worker["worker"]
    db[("PostgreSQL")]
    proxy(["外部のプロキシ"])
    page(["元のページ"])
    llm(["Anthropic の API"])
    browser -->|"画面を開く"| frontend
    browser -->|"API を呼ぶ"| api
    browser -->|"記事を押して開く"| page
    api -->|"記事を読み、既読を記録する"| db
    worker -->|"今日の記事を選び、紙面、冒頭の文章、サムネイルを保存する"| db
    worker -->|"Claude Code で候補の記事を渡し、紙面を受け取る"| llm
    worker -->|"記事のページと画像を取る"| proxy
    proxy --> page
```

## 機能一覧

- [今日](#今日)
- [紙面の構成](edition.md#紙面の構成)
- [組む時刻](edition.md#組む時刻)
- [候補](edition.md#候補)
- [LLM の呼び出し](edition.md#llm-の呼び出し)
- [回数の上限](edition.md#回数の上限)
- [紙面を出せないとき](edition.md#紙面を出せないとき)
- [すべての記事](#すべての記事)
- [既読](#既読)
- [冒頭の文章](preview.md#冒頭の文章)
- [サムネイル](preview.md#サムネイル)
- [情報源の名前の枠](preview.md#情報源の名前の枠)
- [記事のページと画像の取得](preview.md#記事のページと画像の取得)
- [すでにある記事](preview.md#すでにある記事)

## 機能詳細

### 今日

- その日の[紙面](edition.md)があれば紙面を、なければ[新着順の「今日」](#新着順の今日)を表示する。どちらの表示かと、紙面がない理由も出す。
- 残りの件数と、既読の件数も表示する。
- 日付は日本時間で区切る。前の日の分は表示しない。
- 全部読むと、ほかの未読の記事へ案内する。
- 画面を開いている間は、1分ごとに読み直す。

#### 新着順の「今日」

- その日に読む分の記事を、選んだ順に表示する。紙面を出せる日も、いつでも切り替えられるよう選んでおく。
- worker が毎分、その日の分が20件に満たなければ、足りない分を選んで足す。条件に合う記事が少ない日は、20件にならない。
- 選ぶのは、公開から7日以内の未読の記事だけである。日時の決め方は[公開日時と並び](#公開日時と並び)のとおり。
- 1つの情報源で埋まらないよう、情報源ごとに順番に取る。同じ番なら、新しい記事を先にする。
- 一度選んだ記事は、読んでも、新しい記事が来ても入れ替えない。読み終わりが分かるようにするためである。情報源の削除で記事が消えたときは、空いた分を足す。

### すべての記事

- 集めた記事を新着順に表示する。50件ずつ、「続きを読み込む」で足す。
- 情報源と「未読だけ」で絞り込める。条件は URL に残るので、再読み込みしても、ブラウザで戻っても保たれる。
- 開いたあとは自動では読み直さない。「未読だけ」で既読にした記事も、読み直すまでは残る。
- 続きは、最後に表示した記事の位置から読む。読み進める間に記事が増えても、抜けや重なりが出ないようにするためである。

### 既読

| 操作 | 動き |
| --- | --- |
| 記事を押す（マウスの中央のボタンを含む） | 元のページを新しいタブで開き、既読にする |
| 右下の「既読にする」「未読に戻す」を押す | 開かずに既読にする、未読に戻す |

- 題名、冒頭の文章、サムネイル、情報源、日付と、その間の余白のどこを押しても、元のページを開く。右下の「既読にする」「未読に戻す」と、保存に失敗した理由は除く。
- 元のページの URL がない記事と、URL が `http`・`https` でない記事は、どこを押しても開かない。
- 既読の記事は、題名、冒頭の文章、情報源、日付、サムネイルをまとめて薄くし、サムネイルは白黒にする。サムネイルの代わりの[情報源の名前の枠](preview.md#情報源の名前の枠)も、サムネイルと同じにする。もう一度読めるよう、枠の中を除く文字は背景とのコントラスト比4.5:1以上に保つ。
- 「既読にする」「未読に戻す」の位置は、冒頭の文章の有無や情報源の名前の長さで変えない。押しても動かない。
- ブラウザの右クリックや長押しのメニューから開いたときは、既読にならない。
- 保存に失敗すると、元の表示に戻し、理由を表示する。
- 操作のたびに反応を1件足し、上書きしない。記事には、いま既読かどうかも持つ。2つが食い違わないよう、記事の行をロックし、同じトランザクションで書く。

## 画面一覧

| 画面 | パス | 役割 |
| --- | --- | --- |
| 今日 | `/` | 今日の紙面か、今日読む分の記事を読む |
| すべての記事 | `/article` | 集めた記事を新着順に読む。情報源と未読で絞り込む |

## 画面遷移図

```mermaid
flowchart LR
    header(["ヘッダー"])
    today["今日"]
    all["すべての記事"]
    page(["元のページ"])
    source(["情報源"])
    new(["情報源の登録"])
    header -->|"「今日」"| today
    header -->|"「すべての記事」"| all
    today -->|"読み終わったとき「ほかの未読の記事」、記事がないとき「すべての記事を見る」"| all
    today -->|"記事"| page
    all -->|"記事"| page
    today -->|"記事がないとき「情報源の取得の状況を見る」"| source
    all -->|"記事がないとき「情報源の取得の状況を見る」"| source
    today -->|"情報源がないとき「情報源を登録する」"| new
    all -->|"情報源がないとき「情報源を登録する」"| new
```

- ヘッダーは、どの画面にも表示する。

## ビジネスルール

### 公開日時と並び

- 新着順の並びと「公開から7日以内」の判定には、相手サイトが示した公開日時を使う。公開日時がないか、curio が初めて見た日時より後なら、初めて見た日時を使う。
- 初めて見た日時を使った記事は、画面に「〇月〇日に取得」と表示する。

## API一覧

| API | 役割 |
| --- | --- |
| [`GET /api/v1/article/daily_pick`](../../development/api/schema/README.md#get-apiv1articledaily_pick) | 「今日」で、今日の紙面と、今日読む分の記事を読む |
| [`GET /api/v1/article/articles`](../../development/api/schema/README.md#get-apiv1articlearticles) | 「すべての記事」で、条件に合う記事を50件ずつ読む |
| [`GET /api/v1/article/articles/{article_id}/thumbnail`](../../development/api/schema/README.md#get-apiv1articlearticlesarticle_idthumbnail) | 「今日」と「すべての記事」で、サムネイルを読む |
| [`POST /api/v1/feedback/reactions`](../../development/api/schema/README.md#post-apiv1feedbackreactions) | 元のページを開いたとき、既読にしたとき、未読に戻したときに、反応を記録する |

## テーブル一覧

| テーブル | 役割 |
| --- | --- |
| [`articles`](../../development/database/schema/public.articles.md) | 記事と、いま既読かどうかを持つ。情報源の取得が作り、既読の操作が書き換える |
| [`article_contents`](../../development/database/schema/public.article_contents.md) | 記事の本文を持つ。情報源の取得が書く。画面には、冒頭の文章だけを出す |
| [`article_previews`](../../development/database/schema/public.article_previews.md) | 冒頭の文章と、記事のページと画像を取るための状況を持つ |
| [`article_thumbnails`](../../development/database/schema/public.article_thumbnails.md) | 縮小したサムネイルを持つ |
| [`daily_picks`](../../development/database/schema/public.daily_picks.md) | 日ごとに選んだ記事と順番を持つ |
| [`editions`](../../development/database/schema/public.editions.md) | 日ごとの紙面と、その状態を持つ |
| [`edition_topics`](../../development/database/schema/public.edition_topics.md) | 紙面の話題と、LLM が書いた見出し、要約、理由を持つ |
| [`edition_articles`](../../development/database/schema/public.edition_articles.md) | 紙面の候補にした記事と、どの話題に載せたかを持つ |
| [`llm_calls`](../../development/database/schema/public.llm_calls.md) | LLM の呼び出しごとの、モデル、プロンプトの版、トークン数、見積もりの金額を持つ |
| [`reactions`](../../development/database/schema/public.reactions.md) | 反応を1回ごとに残す |
| [`entries`](../../development/database/schema/public.entries.md) | どの情報源に載った記事かを持つ。情報源の取得が書き、絞り込み、情報源の名前の表示、今日の記事の選び方が読む |

```mermaid
erDiagram
  articles {
    bigint id PK
  }
  article_contents {
    bigint id PK
    bigint article_id FK
  }
  article_previews {
    bigint id PK
    bigint article_id FK
  }
  article_thumbnails {
    bigint id PK
    bigint article_id FK
  }
  daily_picks {
    bigint id PK
    bigint article_id FK
  }
  editions {
    bigint id PK
  }
  edition_topics {
    bigint id PK
    bigint edition_id FK
  }
  edition_articles {
    bigint id PK
    bigint edition_id FK
    bigint edition_topic_id FK
    bigint article_id FK
  }
  llm_calls {
    bigint id PK
    bigint edition_id FK
  }
  reactions {
    bigint id PK
    bigint article_id FK
  }
  entries {
    bigint id PK
    bigint source_id FK
    bigint article_id FK
  }
  sources {
    bigint id PK
  }
  articles ||--o| article_contents : "has one"
  articles ||--o| article_previews : "has one"
  articles ||--o| article_thumbnails : "has one"
  articles ||--o{ daily_picks : "has many"
  articles ||--o{ edition_articles : "has many"
  editions ||--o{ edition_topics : "has many"
  editions ||--o{ edition_articles : "has many"
  editions ||--o{ llm_calls : "has many"
  edition_topics |o--o{ edition_articles : "has many"
  articles ||--o{ reactions : "has many"
  articles ||--o{ entries : "has many"
  sources ||--o{ entries : "has many"
```
