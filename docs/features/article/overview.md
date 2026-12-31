# 記事

## 概要

- [情報源](../source/overview.md)から集めた記事を読む機能。
- 「今日」に、LLM が重要度を判断して組んだ[紙面](edition.md)を出す。集めた記事は、すべて「すべての記事」で読める。取っておいた記事は「あとで読む」に並ぶ。
- 一覧には、中身の見当がつくように、LLM が日本語でまとめた[要点](digest.md)か[冒頭の文章](preview.md)、[タグ](tag.md)、サムネイル、[いいねやブックマークの数](social-count.md)を出す。記事を押すと、[記事の画面](reader.md)で本文を読める。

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
    counts(["Zenn と Qiita の API"])
    llm(["Anthropic の API"])
    browser -->|"画面を開く"| frontend
    browser -->|"API を呼ぶ"| api
    browser -->|"元の記事を開く"| page
    api -->|"記事を読み、既読、「あとで読む」、重視するタグ、タブを記録する"| db
    worker -->|"紙面、日本語訳、詳しい要点、要点、タグ、冒頭の文章、本文、サムネイル、いいねやブックマークの数を保存する"| db
    worker -->|"Claude Code で記事を渡し、紙面、日本語訳、詳しい要点、要点、タグを受け取る"| llm
    worker -->|"記事のページと画像、いいねの数を取る"| proxy
    proxy --> page
    proxy --> counts
```

## 機能一覧

- [今日](#今日)
- [紙面](#紙面)
- [すべての記事](#すべての記事)
- [言葉で探す](#言葉で探す)
- [あとで読む](#あとで読む)
- [記事の画面](#記事の画面)
- [日本語訳と詳しい要点](#日本語訳と詳しい要点)
- [既読](#既読)
- [キーボードの操作](#キーボードの操作)
- [要点](#要点)
- [タグ](#タグ)
- [冒頭の文章とサムネイル](#冒頭の文章とサムネイル)
- [いいねやブックマークの数](#いいねやブックマークの数)

## 機能詳細

### 今日

- 組み終えた最新の[紙面](edition.md)を1つ、その紙面の日付とともに表示する。次の紙面ができるまでは、前の日の紙面が残る。
- 紙面がまだ1つもなければ、ないことを表示する。
- 画面を開いている間は、1分ごとに読み直す。

### 紙面

LLM が1日分の記事の重要度を判断し、新聞のような紙面を組む。過去の紙面も日付ごとに読め、「紙面の設定」から、重視するタグを指定し、手動で組み直せる。詳しくは[紙面](edition.md)にある。

- [紙面の構成](edition.md#紙面の構成)
- [日付ごとの紙面](edition.md#日付ごとの紙面)
- [紙面一覧](edition.md#紙面一覧)
- [組む時刻](edition.md#組む時刻)
- [候補](edition.md#候補)
- [重視するタグ](edition.md#重視するタグ)
- [LLM の呼び出し](edition.md#llm-の呼び出し)
- [紙面を組み直す](edition.md#紙面を組み直す)
- [回数の上限](edition.md#回数の上限)
- [LLM の利用量](edition.md#llm-の利用量)
- [組めないとき](edition.md#組めないとき)

### すべての記事

- 集めた記事を新着順に表示する。50件ずつ、「続きを読み込む」で足す。
- 日本時間の日ごとに「今日」「昨日」と日付の見出しで区切り、記事には時刻だけを出す。「すべて」のほかのタブを選ぶか、言葉か情報源で絞り込むと、記事のある日が飛び飛びになるので、区切らずに記事ごとに日付を出す。
- UTC の0時ちょうどの記事には、時刻を出さない。日付しか示さない情報源の記事がこの時刻になり、「9:00」と出すと誤りになるためである。
- 利用者が作った[タブ](tab.md)で、読む記事を切り替える。一覧の左右の[スワイプ](tab.md#スワイプでの切り替え)でも切り替えられる。
- 言葉、情報源、「未読だけ」で、いま見ているタブの中を絞り込める。条件は組み合わせられ、タブと一緒に URL に残るので、再読み込みしても、ブラウザで戻っても保たれる。
- 狭い画面では、記事が画面の下へ押し出されないように、次のようにする。
  - 画面の題名は出さず、読み上げにだけ残す。
  - 検索、絞り込み、記事の見せ方の欄を、画面の一番上に、折り返さずに高さの低い1行で並べる。収まらない欄は、行を横に動かして選ぶ。
  - 欄の行は、読み進めると上へ流れて消え、その下のタブの列だけが画面の上に残る。
- [言葉で探す](#言葉で探す)ときは、100文字まで入力できる。
- 記事の見せ方は、要点か冒頭の文章と、サムネイルを出す「画像あり」と、題名、タグ、情報源、日付、いいねやブックマークの数だけを詰めて並べる「見出しだけ」から選ぶ。選んだ見せ方はブラウザに残り、「あとで読む」と共通である。
- 開いたあとは自動では読み直さず、[前に見ていたタブへ戻っても](tab.md#切り替えたあとの位置)読み直さない。「未読だけ」で既読にした記事も、読み直すまでは残る。
- 続きは、最後に表示した記事の位置から読む。読み進める間に記事が増えても、抜けや重なりが出ないようにするためである。

### 言葉で探す

- どの画面でも、ナビゲーションの「検索」（スマートフォンでは「その他」の中）か `/` で検索の欄を開き、言葉を入れると「すべての記事」の検索の結果へ移る。前の画面の絞り込みは引き継がない。
- 「すべての記事」では、「検索」か `/` で画面の検索欄へ移る。検索欄に言葉を入れ、Enter か、欄の右端の虫めがねの印を押す。ほかの絞り込み、続きの読み込みと組み合わせられる。
- 題名、冒頭の文章、取得した応答にあった本文、[要点](digest.md)と訳した題名のどれかに含む記事を返す。英語の記事も、要点があれば日本語の言葉で見つかる。[記事のページの本文](preview.md#記事のページと画像の取得)とタグは探さない。空白で区切った言葉は、すべて含む記事に絞る。言葉ごとに、含む場所は違ってよい。
- 英字の大文字と小文字、英数字とカタカナの全角と半角は区別しない。
- 日本語は、語の途中からでも一致する。英数字は、単語の先頭からの一致だけを数える。「ai」で「said」や「available」を拾わないためである。「rail」は「rails」に一致し、「sql」は「postgresql」に一致しない。
- これらをつなげて変えた、検索用のテキストを `article_search_texts` に持ち、PostgreSQL の `pg_trgm` の索引で探す。索引は3文字からしか効かないので、日本語の1文字を2つに増やして、2文字の言葉でも効かせる。探す言葉も同じ決まりで変えるので、決まりを変えるときは、すべての記事の検索用のテキストを作り直す。
- 日本語の1文字だけの言葉と、記号だけの言葉には索引が効かず、すべての記事を読むので遅い。
- 先に新しい記事の一部だけを順に調べ、1ページに足りなければ、索引ですべての記事から探す。索引は言葉を含む記事をすべて読むので、多くの記事が含む言葉では遅いためである。
- 検索の結果では、題名、元の題名、要点、冒頭の文章のうち、言葉に合ったところに印を付ける。合ったとみなす決まりは、検索と揃える。印は画面が、もとの文章を分けて付ける。検索の決まりを変えるときは、印の決まりも変える。
- 言葉のどれかが、題名、訳した題名、要点（なければ冒頭の文章）のどこにもない記事には、その言葉の前後を、取得した応答にあった本文から100文字まで抜き出して、要点か冒頭の文章の下に引用の形で出す。そうした言葉が2つ以上あれば、最初の1つの前後だけを出す。検索用のテキストは文字を変えてあり、画面に出せないので、元の本文から抜き出す。
- 検索の結果では、言葉に合った冒頭の文章を途中で省かずに出す。「見出しだけ」の見せ方では、題名にだけ印を付け、抜き出しは出さない。
- 検索用のテキストは、情報源の取得、記事のページの取得、要点の保存が、記事と同じトランザクションで書く。まだない記事には、worker が毎分500件ずつ作る。それまでは、その記事は言葉では見つからない。

### あとで読む

- しおりの印を押すと、記事を取っておく。もう一度押すと外す。「すべての記事」と、紙面の話題で押せる。話題では、代表の記事を取っておく。
- 取っておいた記事は、公開日時によらず、取っておいた日時の新しい順に「あとで読む」に並ぶ。50件ずつ、「続きを読み込む」で足す。続きは、最後の記事の位置から読む。
- 取っておいた記事がなければ、入れ方と「すべての記事」へのリンクだけを表示し、見せ方の切り替えは出さない。
- 既読とは別に持つ。記事を開いても一覧から消えないので、途中で閉じた記事を見失わない。
- 反応には記録しない。反応は好みの学習に使う記録で、「あとで読む」は学習に使わないためである。
- 取っておいた記事も、[情報源の削除](../source/overview.md#情報源の削除)と[サイトの除外](../source/overview.md#サイトの除外)では残さない。
- 「あとで読む」で外した記事は、読み直すまで一覧に残る。押し間違えても、その場で入れ直せる。
- 保存に失敗すると、元の表示に戻し、理由を表示する。

### 記事の画面

一覧と紙面から開き、記事1件の本文を curio の中で読む。詳しくは[記事の画面](reader.md)にある。

- [記事の画面](reader.md#記事の画面)
- [画面に出す本文](reader.md#画面に出す本文)
- [次の話題](reader.md#次の話題)
- [元の位置に戻る](reader.md#元の位置に戻る)

### 日本語訳と詳しい要点

記事の画面で頼むと、LLM が本文の日本語訳と、箇条書きの詳しい要点を書く。書いたものは保存し、次からはすぐ出す。詳しくは[日本語訳と詳しい要点](reading-aid.md)にある。

- [詳しい要点](reading-aid.md#詳しい要点)
- [日本語訳](reading-aid.md#日本語訳)
- [状況](reading-aid.md#状況)
- [LLM の呼び出し](reading-aid.md#llm-の呼び出し)
- [順番と回数の上限](reading-aid.md#順番と回数の上限)

### 既読

| 操作 | 動き |
| --- | --- |
| 記事を押す（マウスの中央のボタンを含む） | [記事の画面](reader.md)を開き、既読にする |
| 丸いチェックの印（「既読にする」「未読に戻す」）を押す | 開かずに既読にする、未読に戻す |

- 題名、要点、冒頭の文章、サムネイル、情報源、日付、いいねやブックマークの数と、その間の余白のどこを押しても、記事の画面を開く。既読と「あとで読む」の印と、保存に失敗した理由は除く。
- 押せる範囲にマウスを乗せると、その範囲の背景を薄く変える。題名だけを変えることはしない。「同じ話題の記事」は、行き先が別なので、乗せた題名の下線だけを変える。
- 記事を同じタブで開くときは、画面が移るまで見た目を変えず、戻ったときに既読の見た目で出す。新しいタブで開いたときは、すぐに既読の見た目にする。
- 既読の記事は、題名、タグ、要点、冒頭の文章、情報源、日付、いいねやブックマークの数、サムネイルをまとめて薄くし、丸いチェックの印を塗りつぶす。サムネイルは白黒にする。サムネイルの代わりの[情報源の名前の枠](preview.md#情報源の名前の枠)も、サムネイルと同じにする。もう一度読めるよう、枠の中を除く文字は背景とのコントラスト比4.5:1以上に保つ。
- 印の位置は、押しても動かない。
- 既読の記録は、記事の画面が記事を読み込んだときに行う。新しいタブで開いても、URL を直接開いても、既読になる。
- 保存に失敗すると、元の表示に戻し、理由を表示する。
- 操作のたびに反応を1件足し、上書きしない。記事には、いま既読かどうかも持つ。2つが食い違わないよう、記事の行をロックし、同じトランザクションで書く。

### キーボードの操作

「今日」、日付ごとの紙面、紙面一覧、「すべての記事」、「あとで読む」と、[記事の画面](reader.md)で使える。`/` は、情報源、記事のタグ、紙面の設定、稼働状況の画面でも使える。

| キー | 動き |
| --- | --- |
| `j`、`k` | 次、前の記事、話題、紙面へ移る。何も選んでいなければ、画面に見えている先頭へ移る |
| `Enter` | 選んでいるものを開く |
| `m` | 選んでいる記事か、記事の画面で読んでいる記事を、既読にする、未読に戻す |
| `s` | 選んでいる記事か、記事の画面で読んでいる記事を、「あとで読む」に入れる、外す |
| `v` | 記事の画面で、元の記事を新しいタブで開く |
| `/` | [言葉で探す](#言葉で探す)欄を開く。「すべての記事」では、画面の検索の欄へ移る |
| `?` | キーの一覧を開く |

文字の入力中、Ctrl、Command、Alt を押している間、ダイアログを開いている間は動かない。

### 要点

何が書いてある記事かを一覧で読めるように、LLM が記事ごとに短い文章を日本語で書く。日本語でない題名は、日本語に訳す。詳しくは[要点](digest.md)にある。

- [一覧での見せ方](digest.md#一覧での見せ方)
- [要点を書く記事](digest.md#要点を書く記事)
- [書く時刻と回数の上限](digest.md#書く時刻と回数の上限)
- [LLM の呼び出し](digest.md#llm-の呼び出し)

### タグ

開く前に何についての記事かが分かるように、LLM が記事ごとにタグを付ける。[タブ](tab.md)に出す記事を選ぶのにも使う。詳しくは[タグ](tag.md)にある。

- [タグの一覧](tag.md#タグの一覧)
- [タグの管理](tag.md#タグの管理)
- [見せ方](tag.md#見せ方)
- [付け方](tag.md#付け方)
- [新しいタグを探す](tag.md#新しいタグを探す)

### タブ

関心ごとに記事をまとめて読めるように、「すべての記事」の一覧を、利用者が作ったタブで切り替える。タブには、選んだタグか情報源の、どれかに当たる記事が出る。詳しくは[タブ](tab.md)にある。

- [タブに出る記事](tab.md#タブに出る記事)
- [タブの編集](tab.md#タブの編集)
- [タブの列](tab.md#タブの列)
- [スワイプでの切り替え](tab.md#スワイプでの切り替え)

### 冒頭の文章とサムネイル

開く前に中身の見当がつくように、一覧に冒頭の文章とサムネイルを出す。取得した応答にないものは、記事のページから取る。詳しくは[冒頭の文章とサムネイル](preview.md)にある。

- [冒頭の文章](preview.md#冒頭の文章)
- [サムネイル](preview.md#サムネイル)
- [情報源の名前の枠](preview.md#情報源の名前の枠)
- [記事のページと画像の取得](preview.md#記事のページと画像の取得)
- [X のポスト](preview.md#x-のポスト)
- [すでにある記事](preview.md#すでにある記事)

### いいねやブックマークの数

記事の重要さの見当がつくように、Zenn と Qiita のいいね、はてなブックマークの数、Hacker News のポイントを、情報源と日時の並びに出す。詳しくは[いいねやブックマークの数](social-count.md)にある。

- [数の種類](social-count.md#数の種類)
- [見せ方](social-count.md#見せ方)
- [数を取る時刻](social-count.md#数を取る時刻)

## 画面一覧

| 画面 | パス | 役割 |
| --- | --- | --- |
| 今日 | `/` | 最新の紙面を読む |
| 紙面一覧 | `/article/edition` | 組み終えた紙面を、その日の話題とともに日付の新しい順に並べる |
| 日付ごとの紙面 | `/article/edition/<日付>` | その日の紙面を読む。前後の紙面へ移る |
| すべての記事 | `/article` | 集めた記事を新着順に読む。[タブ](tab.md)で切り替え、言葉、情報源、未読で絞り込む。[タブの編集](tab.md#タブの編集)もここでする |
| あとで読む | `/article/saved` | 取っておいた記事を読む |
| 記事の画面 | `/article/<記事の ID>` | 記事1件の[本文](reader.md)を読む |
| 記事のタグ | `/article/field` | 記事に付ける[タグ](tag.md#タグの管理)を見て、追加し、名前を変え、除外する |
| 紙面の設定 | `/article/edition-setting` | 紙面で[重視するタグ](edition.md#重視するタグ)を指定する。日付を指定して、[紙面を組み直す](edition.md#紙面を組み直す) |

## 画面遷移図

```mermaid
flowchart LR
    header(["ナビゲーション"])
    today["今日"]
    all["すべての記事"]
    archive["紙面一覧"]
    saved["あとで読む"]
    past["日付ごとの紙面"]
    detail["記事の画面"]
    field["記事のタグ"]
    setting["紙面の設定"]
    page(["元の記事"])
    source(["情報源"])
    new(["情報源の登録"])
    header -->|"「今日」、スマートフォンでは「紙面」"| today
    header -->|"「紙面一覧」（PC だけ）"| archive
    header -->|"「すべての記事」、「検索」で言葉を入れたとき"| all
    header -->|"「あとで読む」"| saved
    header -->|"「記事のタグ」"| field
    header -->|"「紙面の設定」"| setting
    setting -->|"組み直した紙面"| past
    setting -->|"候補の記事"| detail
    setting -->|"「記事のタグ」"| field
    today -->|"話題がないとき「すべての記事を見る」"| all
    today -->|"記事"| detail
    today -->|"前の紙面の日付"| past
    today -->|"「一覧」（スマートフォンだけ）"| archive
    archive -->|"「今日」（スマートフォンだけ）"| today
    archive -->|"紙面"| past
    past -->|"前後の紙面の日付"| past
    past -->|"記事"| detail
    all -->|"記事"| detail
    saved -->|"記事"| detail
    saved -->|"記事がないとき「すべての記事を見る」"| all
    detail -->|"「戻る」（直接開いたとき）"| all
    detail -->|"元の記事を開く"| page
    today -->|"話題がないとき「情報源の取得の状況を見る」"| source
    all -->|"記事がないとき「情報源の取得の状況を見る」"| source
    today -->|"情報源がないとき「情報源を登録する」"| new
    all -->|"情報源がないとき「情報源を登録する」"| new
```

- ナビゲーションは、どの画面にも表示する。スマートフォンでは画面の下に置き、上にはサービス名の帯を置かずに、画面の題名から始める。
- スマートフォンのナビゲーションは、「紙面」「すべての記事」「あとで読む」「その他」の4つである。「紙面」は「今日」を開き、紙面一覧と日付ごとの紙面でも現在地として示す。検索、情報源、記事のタグ、紙面の設定、稼働状況、配色は「その他」に入れる。

## ビジネスルール

### 公開日時と並び

- 新着順の並びと「公開から7日以内」の判定には、相手サイトが示した公開日時を使う。公開日時がないか、curio が初めて見た日時より後なら、初めて見た日時を使う。
- 複数の情報源に載った記事の公開日時は、情報源が示す日時のうち、いちばん早いものにする。はてなブックマークのように、記事の公開日時ではなく、載せた日時を示す情報源があるためである。
- 初めて見た日時を使った記事は、画面に「〇月〇日に取得」と表示する。

## API一覧

| API | 役割 |
| --- | --- |
| [`GET /api/v1/article/editions/latest`](../../development/api/schema/README.md#get-apiv1articleeditionslatest) | 「今日」で、最新の紙面を読む |
| [`GET /api/v1/article/editions`](../../development/api/schema/README.md#get-apiv1articleeditions) | 「紙面一覧」で、紙面の日付、先頭から最大5件の話題、先頭の話題の代表の記事を、50件ずつ読む |
| [`GET /api/v1/article/editions/{issued_on}`](../../development/api/schema/README.md#get-apiv1articleeditionsissued_on) | その日の紙面と、前後の紙面の日付を読む |
| [`GET /api/v1/article/editions/{issued_on}/candidates`](../../development/api/schema/README.md#get-apiv1articleeditionsissued_oncandidates) | 「紙面の設定」で、その日付の紙面を手動で組むときの候補を読む |
| [`GET /api/v1/article/edition_recompositions`](../../development/api/schema/README.md#get-apiv1articleedition_recompositions) | 「紙面の設定」で、組み直しの状況と、今日の残りの回数を読む |
| [`POST /api/v1/article/edition_recompositions`](../../development/api/schema/README.md#post-apiv1articleedition_recompositions) | 紙面の組み直しを始める |
| [`GET /api/v1/article/edition_field_setting`](../../development/api/schema/README.md#get-apiv1articleedition_field_setting) | 「紙面の設定」で、重視するタグの指定を読む |
| [`PUT /api/v1/article/edition_field_setting`](../../development/api/schema/README.md#put-apiv1articleedition_field_setting) | 重視するタグの名前を画面で指定する。空なら指定をやめる |
| [`GET /api/v1/article/articles`](../../development/api/schema/README.md#get-apiv1articlearticles) | 「すべての記事」で、条件に合う記事を50件ずつ読む |
| [`GET /api/v1/article/articles/{id}`](../../development/api/schema/README.md#get-apiv1articlearticlesid) | 記事の画面で、記事1件を本文つきで読む |
| [`GET /api/v1/article/managed_fields`](../../development/api/schema/README.md#get-apiv1articlemanaged_fields) | 「記事のタグ」、「紙面の設定」、「タブの編集」で、除外したタグも含めて、すべてのタグを読む |
| [`POST /api/v1/article/managed_fields`](../../development/api/schema/README.md#post-apiv1articlemanaged_fields) | タグを足す |
| [`PATCH /api/v1/article/managed_fields/{id}`](../../development/api/schema/README.md#patch-apiv1articlemanaged_fieldsid) | タグの名前を変え、除外し、戻す |
| [`GET /api/v1/article/tabs`](../../development/api/schema/README.md#get-apiv1articletabs) | 「すべての記事」で、タブと中身を、出す順に読む |
| [`PUT /api/v1/article/tabs`](../../development/api/schema/README.md#put-apiv1articletabs) | 「タブの編集」で、タブの名前、順番、中身を、まとめて変える |
| [`GET /api/v1/article/articles/{article_id}/thumbnail`](../../development/api/schema/README.md#get-apiv1articlearticlesarticle_idthumbnail) | どの画面でも、サムネイルを読む |
| [`GET /api/v1/article/articles/{article_id}/detailed_digest`](../../development/api/schema/README.md#get-apiv1articlearticlesarticle_iddetailed_digest) | 記事の画面で、詳しい要点と、その状況を読む |
| [`POST /api/v1/article/articles/{article_id}/detailed_digest`](../../development/api/schema/README.md#post-apiv1articlearticlesarticle_iddetailed_digest) | 詳しい要点を頼む |
| [`GET /api/v1/article/articles/{article_id}/translation`](../../development/api/schema/README.md#get-apiv1articlearticlesarticle_idtranslation) | 記事の画面で、日本語訳と、その状況を読む |
| [`POST /api/v1/article/articles/{article_id}/translation`](../../development/api/schema/README.md#post-apiv1articlearticlesarticle_idtranslation) | 日本語訳を頼む |
| [`GET /api/v1/article/saved_articles`](../../development/api/schema/README.md#get-apiv1articlesaved_articles) | 「あとで読む」で、取っておいた記事を50件ずつ読む |
| [`PUT /api/v1/article/saved_articles/{article_id}`](../../development/api/schema/README.md#put-apiv1articlesaved_articlesarticle_id) | 記事を取っておく |
| [`DELETE /api/v1/article/saved_articles/{article_id}`](../../development/api/schema/README.md#delete-apiv1articlesaved_articlesarticle_id) | 取っておいた記事を外す |
| [`POST /api/v1/feedback/reactions`](../../development/api/schema/README.md#post-apiv1feedbackreactions) | 記事の画面を開いたとき、既読にしたとき、未読に戻したときに、反応を記録する |

## テーブル一覧

| テーブル | 役割 |
| --- | --- |
| [`articles`](../../development/database/schema/public.articles.md) | 記事と、いま既読かどうか、「あとで読む」に取っておいた日時を持つ。情報源の取得が作り、既読と「あとで読む」の操作が書き換える |
| [`article_contents`](../../development/database/schema/public.article_contents.md) | 取得した応答にあった本文と、記事のページの本文を別の列に持つ。情報源の取得と記事のページの取得が書く。画面に出す本文は、LLM に渡す本文とは別の列に持つ |
| [`article_search_texts`](../../development/database/schema/public.article_search_texts.md) | 検索用のテキストを持つ。情報源の取得、記事のページの取得、要点の保存が書く |
| [`article_digests`](../../development/database/schema/public.article_digests.md) | LLM が書いた要点と訳した題名、タグを付け終えた日時、LLM に渡した回数を持つ |
| [`article_reading_aids`](../../development/database/schema/public.article_reading_aids.md) | 記事の日本語訳と詳しい要点を、頼まれた日時、始まりと終わりの日時、失敗の理由とともに持つ |
| [`fields`](../../development/database/schema/public.fields.md) | タグの一覧を持つ。要点の保存、新しいタグを探す処理、「記事のタグ」での操作が書く |
| [`article_fields`](../../development/database/schema/public.article_fields.md) | 記事に付けたタグと、その順番を持つ |
| [`article_tabs`](../../development/database/schema/public.article_tabs.md) | タブの名前と順番を持つ。「タブの編集」が書く |
| [`article_tab_fields`](../../development/database/schema/public.article_tab_fields.md) | タブに選んだタグを持つ。「タブの編集」が書き、タグの除外が消す |
| [`article_tab_sources`](../../development/database/schema/public.article_tab_sources.md) | タブに選んだ情報源を持つ。「タブの編集」が書き、情報源の削除で DB が消す |
| [`article_previews`](../../development/database/schema/public.article_previews.md) | 冒頭の文章と、記事のページと画像を取るための状況を持つ |
| [`article_images`](../../development/database/schema/public.article_images.md) | 本文の画像のうち元のページに大きさがないものと、[調べた大きさ](reader.md#本文の画像の大きさ)を持つ |
| [`article_thumbnails`](../../development/database/schema/public.article_thumbnails.md) | 縮小したサムネイルを持つ |
| [`article_social_counts`](../../development/database/schema/public.article_social_counts.md) | いいねやブックマークの数を、種類ごとに、受け取った日時、次に取りに行く時刻とともに持つ。情報源の取得と、数の取得が書く |
| [`editions`](../../development/database/schema/public.editions.md) | 日ごとの紙面と、その状態を持つ |
| [`edition_topics`](../../development/database/schema/public.edition_topics.md) | 紙面の話題と、LLM が書いた見出し、要約、理由を持つ |
| [`edition_articles`](../../development/database/schema/public.edition_articles.md) | 紙面の候補にした記事と、どの話題に載せたかを持つ |
| [`edition_recompositions`](../../development/database/schema/public.edition_recompositions.md) | 紙面の手動の組み直しごとの、日付、始まりと終わりの日時、失敗の理由を持つ |
| [`edition_field_settings`](../../development/database/schema/public.edition_field_settings.md) | 重視するタグの名前の、画面での指定を1行だけ持つ |
| [`llm_calls`](../../development/database/schema/public.llm_calls.md) | LLM の呼び出しごとの、用途、モデル、プロンプトの版、トークン数、見積もりの金額を持つ |
| [`reactions`](../../development/database/schema/public.reactions.md) | 反応を1回ごとに残す |
| [`entries`](../../development/database/schema/public.entries.md) | どの情報源に載った記事かを持つ。情報源の取得が書き、絞り込み、情報源の名前の表示、紙面の候補の選び方が読む |

```mermaid
erDiagram
  articles {
    bigint id PK
  }
  article_contents {
    bigint id PK
    bigint article_id FK
  }
  article_search_texts {
    bigint id PK
    bigint article_id FK
  }
  article_digests {
    bigint id PK
    bigint article_id FK
  }
  article_reading_aids {
    bigint id PK
    bigint article_id FK
  }
  fields {
    bigint id PK
  }
  article_fields {
    bigint id PK
    bigint article_id FK
    bigint field_id FK
  }
  article_tabs {
    bigint id PK
  }
  article_tab_fields {
    bigint id PK
    bigint article_tab_id FK
    bigint field_id FK
  }
  article_tab_sources {
    bigint id PK
    bigint article_tab_id FK
    bigint source_id FK
  }
  article_previews {
    bigint id PK
    bigint article_id FK
  }
  article_thumbnails {
    bigint id PK
    bigint article_id FK
  }
  article_social_counts {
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
  edition_recompositions {
    bigint id PK
  }
  edition_field_settings {
    bigint id PK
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
  articles ||--o| article_search_texts : "has one"
  articles ||--o| article_digests : "has one"
  articles ||--o{ article_reading_aids : "has many"
  articles ||--o{ article_fields : "has many"
  fields ||--o{ article_fields : "has many"
  article_tabs ||--o{ article_tab_fields : "has many"
  fields ||--o{ article_tab_fields : "has many"
  article_tabs ||--o{ article_tab_sources : "has many"
  sources ||--o{ article_tab_sources : "has many"
  articles ||--o| article_previews : "has one"
  articles ||--o| article_thumbnails : "has one"
  articles ||--o{ article_social_counts : "has many"
  articles ||--o{ edition_articles : "has many"
  editions ||--o{ edition_topics : "has many"
  editions ||--o{ edition_articles : "has many"
  editions |o--o{ llm_calls : "has many"
  edition_topics |o--o{ edition_articles : "has many"
  articles ||--o{ reactions : "has many"
  articles ||--o{ entries : "has many"
  sources ||--o{ entries : "has many"
```
