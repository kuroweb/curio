# curio API
## Version: 0.1.0

---
## Article

### [GET] /api/v1/article/articles
#### Parameters

| Name | Located in | Description | Required | Schema | Explode |
| ---- | ---------- | ----------- | -------- | ------ | ------- |
| source_id | query | この情報源に載った記事に絞る | No | long | No |
| kind | query | この種類の記事に絞る | No | [Article.ArticleKind](#articlearticlekind-schema) | No |
| field_id | query | この分野が付いた記事に絞る | No | long | No |
| unread | query | true は未読に絞る | No | boolean, <br>**Default:** false | No |
| query | query | 空白で区切った言葉を、題名、冒頭の文章、本文、要点のどれかに、すべて含む記事に絞る。言葉ごとに、含む場所は違ってよい。英字の大文字と小文字、英数字とカタカナの全角と半角は区別しない。英数字は、単語の先頭からの一致だけを数える。空白だけなら絞り込まない | No | string | No |
| cursor | query | 前の応答の next_cursor。省略すると先頭から返す | No | string | No |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | The request has succeeded. | **application/json**: [Article.ArticleList](#articlearticlelist-schema)<br> |
| 400 | The server could not understand the request due to invalid syntax. | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/articles/{article_id}/thumbnail
幅352、高さ198ピクセルの画像。404 は、thumbnail_url が null の記事のとき

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| article_id | path |  | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | The request has succeeded. | **image/webp**: binary<br> |
| 404 | The server cannot find the requested resource. | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/edition_recompositions
#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | The request has succeeded. | **application/json**: [Article.EditionRecompositionList](#articleeditionrecompositionlist-schema)<br> |

### [POST] /api/v1/article/edition_recompositions
紙面があれば置き換え、なければ作る。非同期に組み、組めなければ元の紙面を残す。400 は、組めない日付か、同じ日付を組んでいる途中か、1日の回数を使い切ったとき。409 は、同じ日付の要求が重なったとき

#### Request Body

| Required | Schema |
| -------- | ------ |
|  Yes | **application/json**: [Article.CreateEditionRecompositionRequest](#articlecreateeditionrecompositionrequest-schema)<br> |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 202 | The request has been accepted for processing, but processing has not yet completed. | **application/json**: [Article.EditionRecomposition](#articleeditionrecomposition-schema)<br> |
| 400 | The server could not understand the request due to invalid syntax. | **application/json**: [Common.Error](#commonerror-schema)<br> |
| 409 | The request conflicts with the current state of the server. | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/editions
#### Parameters

| Name | Located in | Description | Required | Schema | Explode |
| ---- | ---------- | ----------- | -------- | ------ | ------- |
| cursor | query | 前の応答の next_cursor。省略すると先頭から返す | No | string | No |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | The request has succeeded. | **application/json**: [Article.EditionList](#articleeditionlist-schema)<br> |
| 400 | The server could not understand the request due to invalid syntax. | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/editions/latest
#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | The request has succeeded. | **application/json**: [Article.LatestEdition](#articlelatestedition-schema)<br> |

### [GET] /api/v1/article/editions/{issued_on}
404 は、組み終えた紙面がない日付のとき

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| issued_on | path |  | Yes | date |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | The request has succeeded. | **application/json**: [Article.Edition](#articleedition-schema)<br> |
| 404 | The server cannot find the requested resource. | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/editions/{issued_on}/candidates
この日付の紙面を手動で組むときの候補。LLM は呼ばない。400 は、組めない日付のとき

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| issued_on | path |  | Yes | date |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | The request has succeeded. | **application/json**: [Article.EditionCandidateList](#articleeditioncandidatelist-schema)<br> |
| 400 | The server could not understand the request due to invalid syntax. | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/editions/{issued_on}/topics/{topic_id}/deep_dive
404 は、その日の紙面に話題がないか、深掘りがないとき

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| issued_on | path |  | Yes | date |
| topic_id | path |  | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | The request has succeeded. | **application/json**: [Article.DeepDive](#articledeepdive-schema)<br> |
| 404 | The server cannot find the requested resource. | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/fields
#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | The request has succeeded. | **application/json**: [Article.FieldList](#articlefieldlist-schema)<br> |

### [GET] /api/v1/article/saved_articles
#### Parameters

| Name | Located in | Description | Required | Schema | Explode |
| ---- | ---------- | ----------- | -------- | ------ | ------- |
| cursor | query | 前の応答の next_cursor。省略すると先頭から返す | No | string | No |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | The request has succeeded. | **application/json**: [Article.SavedArticleList](#articlesavedarticlelist-schema)<br> |
| 400 | The server could not understand the request due to invalid syntax. | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [PUT] /api/v1/article/saved_articles/{article_id}
取っておく。取っておいた記事なら何も変えず、並びも変わらない

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| article_id | path |  | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 204 | There is no content to send for this request, but the headers may be useful.  |  |
| 404 | The server cannot find the requested resource. | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [DELETE] /api/v1/article/saved_articles/{article_id}
外す。取っておいていない記事なら何も変えない

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| article_id | path |  | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 204 | There is no content to send for this request, but the headers may be useful.  |  |
| 404 | The server cannot find the requested resource. | **application/json**: [Common.Error](#commonerror-schema)<br> |

---
## Feedback

### [POST] /api/v1/feedback/reactions
記録を1件足す。opened と read で既読に、unread で未読になる

#### Request Body

| Required | Schema |
| -------- | ------ |
|  Yes | **application/json**: [Feedback.CreateReactionRequest](#feedbackcreatereactionrequest-schema)<br> |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 201 | The request has succeeded and a new resource has been created as a result. | **application/json**: [Feedback.Reaction](#feedbackreaction-schema)<br> |
| 400 | The server could not understand the request due to invalid syntax. | **application/json**: [Common.Error](#commonerror-schema)<br> |
| 404 | The server cannot find the requested resource. | **application/json**: [Common.Error](#commonerror-schema)<br> |

---
## Source

### [GET] /api/v1/source/sources
#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | The request has succeeded. | **application/json**: [Source.SourceList](#sourcesourcelist-schema)<br> |

### [POST] /api/v1/source/sources
409 は同じ URL か、同じ検索語とポイントの下限が登録済みのとき

#### Request Body

| Required | Schema |
| -------- | ------ |
|  Yes | **application/json**: [Source.CreateSourceRequest](#sourcecreatesourcerequest-schema)<br> |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 201 | The request has succeeded and a new resource has been created as a result. | **application/json**: [Source.Source](#sourcesource-schema)<br> |
| 400 | The server could not understand the request due to invalid syntax. | **application/json**: [Common.Error](#commonerror-schema)<br> |
| 409 | The request conflicts with the current state of the server. | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/source/sources/{id}
#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| id | path |  | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | The request has succeeded. | **application/json**: [Source.Source](#sourcesource-schema)<br> |
| 404 | The server cannot find the requested resource. | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [PATCH] /api/v1/source/sources/{id}
409 は同じ URL か、同じ検索語とポイントの下限が登録済みのとき

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| id | path |  | Yes | long |

#### Request Body

| Required | Schema |
| -------- | ------ |
|  Yes | **application/json**: [Source.UpdateSourceRequest](#sourceupdatesourcerequest-schema)<br> |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | The request has succeeded. | **application/json**: [Source.Source](#sourcesource-schema)<br> |
| 400 | The server could not understand the request due to invalid syntax. | **application/json**: [Common.Error](#commonerror-schema)<br> |
| 404 | The server cannot find the requested resource. | **application/json**: [Common.Error](#commonerror-schema)<br> |
| 409 | The request conflicts with the current state of the server. | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [DELETE] /api/v1/source/sources/{id}
この情報源だけから集めた記事も、その反応と一緒に消す。「あとで読む」に取っておいた記事も含む

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| id | path |  | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 204 | There is no content to send for this request, but the headers may be useful.  |  |
| 404 | The server cannot find the requested resource. | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/source/sources/{id}/deletion_preview
消したときの影響を調べる。何も消さない

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| id | path |  | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | The request has succeeded. | **application/json**: [Source.DeletionPreview](#sourcedeletionpreview-schema)<br> |
| 404 | The server cannot find the requested resource. | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [POST] /api/v1/source/sources/{id}/fetch
次の予定を待たずに取得する。取得を待っている間は何もしない。400 は休止中のとき

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| id | path |  | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 202 | The request has been accepted for processing, but processing has not yet completed. | **application/json**: [Source.Source](#sourcesource-schema)<br> |
| 400 | The server could not understand the request due to invalid syntax. | **application/json**: [Common.Error](#commonerror-schema)<br> |
| 404 | The server cannot find the requested resource. | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [POST] /api/v1/source/trial_fetches
取得は非同期に行う。結果は返した id で読む

#### Request Body

| Required | Schema |
| -------- | ------ |
|  Yes | **application/json**: [Source.CreateTrialFetchRequest](#sourcecreatetrialfetchrequest-schema)<br> |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 202 | The request has been accepted for processing, but processing has not yet completed. | **application/json**: [Source.TrialFetch](#sourcetrialfetch-schema)<br> |
| 400 | The server could not understand the request due to invalid syntax. | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/source/trial_fetches/{id}
作ってから1日で消える

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| id | path |  | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | The request has succeeded. | **application/json**: [Source.TrialFetch](#sourcetrialfetch-schema)<br> |
| 404 | The server cannot find the requested resource. | **application/json**: [Common.Error](#commonerror-schema)<br> |

---
## Status

### [GET] /api/v1/status
503 は DB に接続できないとき

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | The request has succeeded. | **application/json**: [Status.Status](#statusstatus-schema)<br> |
| 503 | Service unavailable. | **application/json**: [Status.Status](#statusstatus-schema)<br> |

---
### Schemas

#### Article.Article Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long |  | Yes |
| title | string | 元の題名 | Yes |
| url | string or null | 元のページの URL。null は URL のない記事 | Yes |
| excerpt | string or null | 冒頭の文章。タグを除いたテキストで、200文字を超える分は切って「…」を付ける。null は取れていない | Yes |
| digest | [Article.ArticleDigest](#articlearticledigest-schema) or null | LLM が書いた要点と、訳した題名。null は、まだ書いていないか、どちらもない | Yes |
| kind | [Article.ArticleKind](#articlearticlekind-schema) or null | LLM が選んだ記事の種類。null は、まだ選んでいないか、どれにも当たらない | Yes |
| fields | [ [Article.Field](#articlefield-schema) ] | LLM が付けた、何についての記事かを表す分野。最も当てはまる順に2つまで。空は、まだ付けていないか、決められない | Yes |
| thumbnail_url | string or null | サムネイルのパス。null は画像がない | Yes |
| published_at | dateTime or null | 相手サイトが示した公開日時。間違っていることもある。null は不明 | Yes |
| posted_at | dateTime | 新着順の並びに使う日時。公開日時が不明か、curio が初めて見た日時より後なら、初めて見た日時 | Yes |
| read | boolean |  | Yes |
| saved | boolean | 「あとで読む」に取っておいているか。既読とは関係しない | Yes |
| sources | [ [Article.ArticleSource](#articlearticlesource-schema) ] | この記事を載せた情報源。先に載せた順 | Yes |

#### Article.ArticleDifference Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| article_id | long | topic の articles にある記事の id | Yes |
| text | string | LLM が書いた、ほかの記事との違い | Yes |

#### Article.ArticleDigest Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| title | string or null | 日本語に訳した題名。null は、元の題名が日本語か、訳さずに残す題名 | Yes |
| summary | string or null | 何が書いてあるかを、LLM が日本語の短い文章にまとめたもの。null は、材料が足りずに書けない | Yes |

#### Article.ArticleKind Schema

release はリリース、incident は障害・脆弱性、news はニュース、guide は解説、experience は体験談、opinion は意見、research は研究・調査、tool はツール・作品

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Article.ArticleKind | string, <br>**Available values:** "release", "incident", "news", "guide", "experience", "opinion", "research", "tool" | release はリリース、incident は障害・脆弱性、news はニュース、guide は解説、experience は体験談、opinion は意見、research は研究・調査、tool はツール・作品 |  |

#### Article.ArticleList Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| articles | [ [Article.Article](#articlearticle-schema) ] | posted_at の新しい順。50件まで | Yes |
| next_cursor | string or null | 続きを読むときに cursor に渡す値。null は続きがない | Yes |

#### Article.ArticleSource Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long |  | Yes |
| name | string |  | Yes |

#### Article.CreateEditionRecompositionRequest Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| issued_on | date | 組む紙面の日付。日本時間の今日まで。今日は朝6時を過ぎてから指定できる | Yes |

#### Article.DeepDive Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| topic | [Article.EditionTopic](#articleeditiontopic-schema) |  | Yes |
| what_happened | [ [Article.DeepDiveParagraph](#articledeepdiveparagraph-schema) ] | 何が起きたか。1段落以上ある | Yes |
| what_changes | [ [Article.DeepDiveParagraph](#articledeepdiveparagraph-schema) ] | 何が変わるか。空は、記事に書かれていない | Yes |
| who_is_affected | [ [Article.DeepDiveParagraph](#articledeepdiveparagraph-schema) ] | 誰に関係するか。空は、記事に書かれていない | Yes |
| differences | [ [Article.ArticleDifference](#articlearticledifference-schema) ] | 記事ごとの違い。topic の articles の順。空は、比べる記事がないか、違いがない | Yes |

#### Article.DeepDiveParagraph Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| text | string | LLM が書いた文章 | Yes |
| article_ids | [ long ] | もとになった記事の id。topic の articles にあるものだけを、その順で返す。空は、もとになった記事がすべて消えた | Yes |

#### Article.Edition Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| issued_on | date | 紙面の日付。日本時間 | Yes |
| previous_issued_on | date or null | 1つ前の紙面の日付。紙面のない日は飛ばす。null は前の紙面がない | Yes |
| next_issued_on | date or null | 1つ後の紙面の日付。紙面のない日は飛ばす。null は後の紙面がない | Yes |
| topics | [ [Article.EditionTopic](#articleeditiontopic-schema) ] | 載せた話題。一面（ない日もある）、主な話題、その他の話題の順で、その中では重要な順 | Yes |

#### Article.EditionCandidateList Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| articles | [ [Article.Article](#articlearticle-schema) ] | LLM に渡す記事。posted_at の新しい順。60件まで | Yes |
| omitted_count | integer | 候補が多すぎて、LLM に渡さない記事の件数 | Yes |

#### Article.EditionList Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| editions | [ [Article.EditionSummary](#articleeditionsummary-schema) ] | 組み終えた紙面。issued_on の新しい順。50件まで | Yes |
| next_cursor | string or null | 続きを読むときに cursor に渡す値。null は続きがない | Yes |

#### Article.EditionRecomposition Schema

紙面の手動の組み直し

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long |  | Yes |
| issued_on | date | 組む紙面の日付。日本時間 | Yes |
| status | [Article.EditionRecompositionStatus](#articleeditionrecompositionstatus-schema) |  | Yes |
| error | string or null | 組めなかった理由。null は失敗していない | Yes |
| created_at | dateTime |  | Yes |

#### Article.EditionRecompositionList Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| recompositions | [ [Article.EditionRecomposition](#articleeditionrecomposition-schema) ] | 新しい順。10件まで | Yes |
| remaining_count | integer | 日本時間の今日、あと何回 LLM を呼べるか | Yes |

#### Article.EditionRecompositionStatus Schema

queued は順番待ち、running は組んでいる途中、succeeded は組み終えた、failed は組めなかった

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Article.EditionRecompositionStatus | string, <br>**Available values:** "queued", "running", "succeeded", "failed" | queued は順番待ち、running は組んでいる途中、succeeded は組み終えた、failed は組めなかった |  |

#### Article.EditionSection Schema

front は一面、main は主な話題、brief はその他の話題

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Article.EditionSection | string, <br>**Available values:** "front", "main", "brief" | front は一面、main は主な話題、brief はその他の話題 |  |

#### Article.EditionSummary Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| issued_on | date | 紙面の日付。日本時間 | Yes |
| topics | [ [Article.EditionTopicSummary](#articleeditiontopicsummary-schema) ] | 先頭の話題から5件まで。紙面の順。空は話題がない | Yes |
| lead_article | [Article.Article](#articlearticle-schema) or null | 先頭の話題の代表の記事。null は話題がない | Yes |

#### Article.EditionTopic Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long |  | Yes |
| section | [Article.EditionSection](#articleeditionsection-schema) |  | Yes |
| headline | string | LLM が書いた見出し | Yes |
| summary | string or null | LLM が書いた要約。null はその他の話題 | Yes |
| reason | string or null | LLM が書いた、重要と見た理由。null はその他の話題 | Yes |
| has_deep_dive | boolean | 深掘りを読めるか。その他の話題はいつも false | Yes |
| articles | [ [Article.Article](#articlearticle-schema) ] | 話題にまとめた記事。先頭が代表の記事で、1件以上ある | Yes |

#### Article.EditionTopicSummary Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long |  | Yes |
| section | [Article.EditionSection](#articleeditionsection-schema) |  | Yes |
| headline | string | LLM が書いた見出し | Yes |

#### Article.Field Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long |  | Yes |
| name | string |  | Yes |

#### Article.FieldList Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| fields | [ [Article.Field](#articlefield-schema) ] | 公開から30日以内の記事に付いた分野。名前の順 | Yes |

#### Article.LatestEdition Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| edition | [Article.Edition](#articleedition-schema) or null | 組み終えた紙面のうち、最も新しいもの。null は、組み終えた紙面がまだない | Yes |

#### Article.SavedArticleList Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| articles | [ [Article.Article](#articlearticle-schema) ] | 取っておいた日時の新しい順。50件まで | Yes |
| next_cursor | string or null | 続きを読むときに cursor に渡す値。null は続きがない | Yes |

#### Common.Error Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| error | [Common.ErrorDetail](#commonerrordetail-schema) |  | Yes |

#### Common.ErrorDetail Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| code | integer | HTTP ステータスと同じ値 | Yes |
| message | string |  | Yes |
| details | [  ] |  | Yes |

#### Feedback.CreateReactionRequest Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| article_id | long |  | Yes |
| kind | [Feedback.ReactionKind](#feedbackreactionkind-schema) |  | Yes |

#### Feedback.Reaction Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long |  | Yes |
| article_id | long |  | Yes |
| kind | [Feedback.ReactionKind](#feedbackreactionkind-schema) |  | Yes |
| created_at | dateTime |  | Yes |

#### Feedback.ReactionKind Schema

opened は元のページを開いた、read は開かずに既読にした、unread は未読に戻した

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Feedback.ReactionKind | string, <br>**Available values:** "opened", "read", "unread" | opened は元のページを開いた、read は開かずに既読にした、unread は未読に戻した |  |

#### Source.CreateSourceRequest Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| name | [Source.SourceName](#sourcesourcename-schema) |  | Yes |
| fetch_method | [Source.FetchMethod](#sourcefetchmethod-schema) |  | No |
| url | [Source.FeedUrl](#sourcefeedurl-schema) | rss では必須。hacker_news では指定できない | No |
| search_query | [Source.SearchQuery](#sourcesearchquery-schema) or null | rss では指定できない。null は、検索語で絞らず、ポイントの下限を満たすすべての投稿 | No |
| min_points | [Source.MinPoints](#sourceminpoints-schema) | hacker_news では必須。rss では指定できない | No |
| fetch_interval_minutes | integer, <br>**Default:** null or null | 取得間隔（分）。null は投稿頻度から自動で決める | No |
| enabled | boolean, <br>**Default:** true |  | No |
| read_article_pages | boolean | 取得した応答で足りないときに、記事のページも読んで冒頭の文章と画像を補うか。省略すると、rss は true、hacker_news は false | No |

#### Source.CreateTrialFetchRequest Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| fetch_method | [Source.FetchMethod](#sourcefetchmethod-schema) |  | No |
| url | [Source.FeedUrl](#sourcefeedurl-schema) | rss では必須。hacker_news では指定できない | No |
| search_query | [Source.SearchQuery](#sourcesearchquery-schema) or null | rss では指定できない。null は、検索語で絞らず、ポイントの下限を満たすすべての投稿 | No |
| min_points | [Source.MinPoints](#sourceminpoints-schema) | hacker_news では必須。rss では指定できない | No |

#### Source.DeletionPreview Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| deleted_article_count | integer | 一緒に消える記事の件数。この情報源だけから集めた記事 | Yes |
| deleted_saved_article_count | integer | 一緒に消える記事のうち、「あとで読む」に取っておいた記事の件数 | Yes |
| kept_article_count | integer | 残る記事の件数。ほかの情報源にも載った記事 | Yes |

#### Source.FeedUrl Schema

http か https の URL。ユーザー名とパスワードは含められない。フラグメントは除いて保存する

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Source.FeedUrl | string | http か https の URL。ユーザー名とパスワードは含められない。フラグメントは除いて保存する |  |

#### Source.FetchMethod Schema

取得方法。rss は RSS と Atom、hacker_news は Hacker News の投稿の検索

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Source.FetchMethod | string, <br>**Available values:** "rss", "hacker_news" | 取得方法。rss は RSS と Atom、hacker_news は Hacker News の投稿の検索 |  |

#### Source.MinPoints Schema

投稿のポイントの下限

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Source.MinPoints | integer | 投稿のポイントの下限 |  |

#### Source.SearchQuery Schema

投稿の題名を探す検索語。前後の空白を除いて保存する。空白で区切るとすべての語、"" で囲むと語の並び、語の前に - を付けると除外

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Source.SearchQuery | string | 投稿の題名を探す検索語。前後の空白を除いて保存する。空白で区切るとすべての語、"" で囲むと語の並び、語の前に - を付けると除外 |  |

#### Source.Source Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long |  | Yes |
| name | string |  | Yes |
| fetch_method | [Source.FetchMethod](#sourcefetchmethod-schema) |  | Yes |
| url | string | 取得する URL。hacker_news では、検索語とポイントの下限から作る | Yes |
| search_query | [Source.SearchQuery](#sourcesearchquery-schema) or null | null は、rss か、検索語で絞らない hacker_news | Yes |
| min_points | [Source.MinPoints](#sourceminpoints-schema) or null | null は rss | Yes |
| fetch_interval_minutes | integer or null | 取得間隔（分）。null は投稿頻度から自動で決める | Yes |
| enabled | boolean | false は休止中 | Yes |
| read_article_pages | boolean | 取得した応答で足りないときに、記事のページも読んで冒頭の文章と画像を補うか | Yes |
| fetching | boolean | 登録済みの取得が終わっていないか | Yes |
| next_fetch_at | dateTime | 次に取得する予定の時刻。休止中は、再開したときにこの時刻から予定に戻る | Yes |
| last_succeeded_at | dateTime or null | いまの URL で最後に成功した時刻。変更がなかった取得も含む。null は成功したことがない | Yes |
| item_count | integer or null | 最後に読み取れた件数。null は、いまの URL で読み取れたことがない | Yes |
| new_item_count | integer or null | 最後に読み取れた取得での新着の件数。変更がなければ 0 | Yes |
| all_items_new | boolean | 最後に読み取れた取得が全件新着で、取りこぼした疑いがあるか | Yes |
| failure_count | integer | 連続で失敗した回数。プロキシの失敗は数えない | Yes |
| last_error | string or null | 最後の取得が失敗した理由。null は失敗していない | Yes |

#### Source.SourceList Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| sources | [ [Source.Source](#sourcesource-schema) ] | 登録した順 | Yes |

#### Source.SourceName Schema

前後の空白を除いて保存する

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Source.SourceName | string | 前後の空白を除いて保存する |  |

#### Source.TrialFetch Schema

登録前の試し取得。情報源と記事は保存しない

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long |  | Yes |
| url | string | 取得する URL。hacker_news では、検索語とポイントの下限から作る | Yes |
| finished_at | dateTime or null | null は終わっていない | Yes |
| item_count | integer or null | 読み取れた件数。null は終わっていないか、失敗した | Yes |
| titles | [ string ] | 読み取れた記事の題名。先頭の20件まで | Yes |
| error | string or null | 失敗した理由。null は失敗していない | Yes |

#### Source.UpdateSourceRequest Schema

省略した項目は変えない。取得方法は変えられない。url、search_query、min_points を変えると、取得の状況を消してすぐに取得する

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| name | [Source.SourceName](#sourcesourcename-schema) |  | No |
| url | [Source.FeedUrl](#sourcefeedurl-schema) | hacker_news では指定できない | No |
| search_query | [Source.SearchQuery](#sourcesearchquery-schema) or null | rss では指定できない。null は、検索語で絞らず、ポイントの下限を満たすすべての投稿 | No |
| min_points | [Source.MinPoints](#sourceminpoints-schema) | rss では指定できない | No |
| fetch_interval_minutes | integer or null | 取得間隔（分）。null は投稿頻度から自動で決める | No |
| enabled | boolean |  | No |
| read_article_pages | boolean | 取得した応答で足りないときに、記事のページも読んで冒頭の文章と画像を補うか | No |

#### Status.DatabaseState Schema

DB に接続できるか

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Status.DatabaseState | string, <br>**Available values:** "ok", "unavailable" | DB に接続できるか |  |

#### Status.EditionState Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| issued_on | date | 紙面の日付。日本時間 | Yes |
| status | [Status.EditionStatus](#statuseditionstatus-schema) |  | Yes |

#### Status.EditionStatus Schema

composing は組んでいる途中、published は組み終えた、not_configured は Claude のトークンが未設定、failed は決めた回数だけ失敗した

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Status.EditionStatus | string, <br>**Available values:** "composing", "published", "not_configured", "failed" | composing は組んでいる途中、published は組み終えた、not_configured は Claude のトークンが未設定、failed は決めた回数だけ失敗した |  |

#### Status.Status Schema

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| database | [Status.DatabaseState](#statusdatabasestate-schema) |  | Yes |
| worker_last_processed_at | dateTime or null | worker が最後に定期タスクを処理した時刻。まだ処理していないときと、DB に接続できないときは null | Yes |
| latest_edition | [Status.EditionState](#statuseditionstate-schema) or null | 組み終えていないものも含めて、最も新しい紙面。まだないときと、DB に接続できないときは null | Yes |
