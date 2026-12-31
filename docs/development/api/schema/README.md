# curio API
登録した情報源から集めた記事を、選別して読む API。日時は UTC で返す。変更の要求は、同じオリジンの画面からだけ受け付け、ほかには 403 を返す。403 の本文は Common.Error ではなく、error に文字列の cross_site_request だけを入れる。どのエンドポイントも、想定外のエラーでは 503 と Common.Error を返す

## Version: 0.1.0

---
## Article
集めた記事、タグ、紙面を読む。記事を「あとで読む」に取っておく

### [GET] /api/v1/article/articles
集めた記事を新着順に返す。条件を組み合わせると、すべてに当てはまる記事に絞る

#### Parameters

| Name | Located in | Description | Required | Schema | Explode |
| ---- | ---------- | ----------- | -------- | ------ | ------- |
| source_id | query | この情報源に載った記事に絞る | No | long | No |
| field_id | query | このタグが付いた記事に絞る | No | long | No |
| tab_id | query | このタブに入る記事に絞る。ないタブなら0件 | No | long | No |
| unread | query | true は未読に絞る | No | boolean, <br>**Default:** false | No |
| query | query | 空白で区切った言葉を、題名、冒頭の文章、取得した応答にあった本文、要点と訳した題名のどれかに、すべて含む記事に絞る。言葉ごとに、含む場所は違ってよい。英字の大文字と小文字、英数字とカタカナの全角と半角は区別しない。英数字は、単語の先頭からの一致だけを数える。空白だけなら絞り込まない | No | string | No |
| cursor | query | 前の応答の next_cursor。省略すると先頭から返す | No | string | No |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 条件に合う記事 | **application/json**: [Article.ArticleList](#articlearticlelist-schema)<br> |
| 400 | query が100文字を超えるか、ほかの条件か cursor の値が正しくない | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/articles/{article_id}/detailed_digest
記事の詳しい要点と、その状況を返す

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| article_id | path | 読む記事の ID | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 詳しい要点と、その状況 | **application/json**: [Article.ArticleDetailedDigest](#articlearticledetaileddigest-schema)<br> |
| 404 | 記事がない | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [POST] /api/v1/article/articles/{article_id}/detailed_digest
記事の詳しい要点を頼む。非同期に書く。書き終えているか、書いている途中なら、新しく始めずにその状況を返す

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| article_id | path | まとめる記事の ID | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 202 | 受け付けた詳しい要点の状況 | **application/json**: [Article.ArticleDetailedDigest](#articlearticledetaileddigest-schema)<br> |
| 400 | 本文がないか短いか、1日の回数を使い切った | **application/json**: [Common.Error](#commonerror-schema)<br> |
| 404 | 記事がない | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/articles/{article_id}/thumbnail
記事のサムネイルを返す。ブラウザに1日キャッシュさせる

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| article_id | path | サムネイルを読む記事の ID | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 幅352、高さ198ピクセルの WebP の画像 | **image/webp**: binary<br> |
| 404 | 記事がないか、記事の thumbnail_url が null | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/articles/{article_id}/translation
記事の日本語訳と、その状況を返す

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| article_id | path | 読む記事の ID | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 日本語訳と、その状況 | **application/json**: [Article.ArticleTranslation](#articlearticletranslation-schema)<br> |
| 404 | 記事がない | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [POST] /api/v1/article/articles/{article_id}/translation
記事の日本語訳を頼む。非同期に訳す。訳し終えているか、訳している途中なら、新しく始めずにその状況を返す

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| article_id | path | 訳す記事の ID | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 202 | 受け付けた日本語訳の状況 | **application/json**: [Article.ArticleTranslation](#articlearticletranslation-schema)<br> |
| 400 | 本文がないか、日本語の記事か、1日の回数を使い切った | **application/json**: [Common.Error](#commonerror-schema)<br> |
| 404 | 記事がない | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/articles/{id}
記事1件を、本文つきで返す。既読にはしない

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| id | path | 読む記事の ID | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 本文つきの記事 | **application/json**: [Article.ArticleDetail](#articlearticledetail-schema)<br> |
| 404 | 記事がない | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/edition_field_setting
紙面の重要度を判断するときに重視するタグを返す

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 重視するタグ | **application/json**: [Article.EditionFieldSetting](#articleeditionfieldsetting-schema)<br> |

### [PUT] /api/v1/article/edition_field_setting
重視するタグを画面での指定に変える。次に紙面を組むときから使い、組み終えた紙面は変えない

#### Request Body

| Required | Schema |
| -------- | ------ |
|  Yes | **application/json**: [Article.UpdateEditionFieldSettingRequest](#articleupdateeditionfieldsettingrequest-schema)<br> |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 変えたあとの重視するタグ | **application/json**: [Article.EditionFieldSetting](#articleeditionfieldsetting-schema)<br> |
| 400 | names がないか、足した名前が長すぎるか、多すぎる | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/edition_recompositions
最近の組み直しと、今日の残りの回数を返す

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 組み直しの状況 | **application/json**: [Article.EditionRecompositionList](#articleeditionrecompositionlist-schema)<br> |

### [POST] /api/v1/article/edition_recompositions
紙面があれば置き換え、なければ作る。非同期に組み、組めなければ元の紙面を残す

#### Request Body

| Required | Schema |
| -------- | ------ |
|  Yes | **application/json**: [Article.CreateEditionRecompositionRequest](#articlecreateeditionrecompositionrequest-schema)<br> |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 202 | 受け付けた組み直し | **application/json**: [Article.EditionRecomposition](#articleeditionrecomposition-schema)<br> |
| 400 | 組めない日付か、同じ日付を組んでいる途中か、1日の回数を使い切った | **application/json**: [Common.Error](#commonerror-schema)<br> |
| 409 | 同じ日付の要求が重なった | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/editions
組み終えた紙面を、日付の新しい順に返す

#### Parameters

| Name | Located in | Description | Required | Schema | Explode |
| ---- | ---------- | ----------- | -------- | ------ | ------- |
| cursor | query | 前の応答の next_cursor。省略すると先頭から返す | No | string | No |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 組み終えた紙面 | **application/json**: [Article.EditionList](#articleeditionlist-schema)<br> |
| 400 | cursor の値が正しくない | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/editions/latest
組み終えた紙面のうち、最も新しいものを返す。今日の紙面がまだなければ、それより前の日のもの

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 最新の紙面 | **application/json**: [Article.LatestEdition](#articlelatestedition-schema)<br> |

### [GET] /api/v1/article/editions/{issued_on}
指定した日付の紙面を返す

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| issued_on | path | 紙面の日付。日本時間 | Yes | date |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | その日の紙面 | **application/json**: [Article.Edition](#articleedition-schema)<br> |
| 404 | その日に組み終えた紙面がない | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/editions/{issued_on}/candidates
この日付の紙面を手動で組むときの候補を返す。LLM は呼ばない

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| issued_on | path | 紙面の日付。日本時間の今日まで。今日は朝6時を過ぎてから指定できる | Yes | date |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 候補の記事 | **application/json**: [Article.EditionCandidateList](#articleeditioncandidatelist-schema)<br> |
| 400 | 組めない日付 | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/field_tab_setting
タブに出すタグを返す

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | タブに出すタグ | **application/json**: [Article.FieldTabSetting](#articlefieldtabsetting-schema)<br> |

### [PUT] /api/v1/article/field_tab_setting
タブに出すタグと順番を、まとめて変える。渡さなかったタグはタブから外す

#### Request Body

| Required | Schema |
| -------- | ------ |
|  Yes | **application/json**: [Article.UpdateFieldTabSettingRequest](#articleupdatefieldtabsettingrequest-schema)<br> |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 変えたあとのタブに出すタグ | **application/json**: [Article.FieldTabSetting](#articlefieldtabsetting-schema)<br> |
| 400 | field_ids がないか、同じ ID が2つあるか、除外したタグか、ないタグが入っている | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/fields
記事の絞り込みに使うタグをすべて返す

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 絞り込みに使うタグ | **application/json**: [Article.FieldList](#articlefieldlist-schema)<br> |

### [GET] /api/v1/article/managed_fields
絞り込みに出ないタグと、除外したタグも含めて、すべてのタグを返す

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | すべてのタグ | **application/json**: [Article.ManagedFieldList](#articlemanagedfieldlist-schema)<br> |

### [POST] /api/v1/article/managed_fields
タグを足す。記事がまだなくても、足してから30日は LLM が選ぶ

#### Request Body

| Required | Schema |
| -------- | ------ |
|  Yes | **application/json**: [Article.CreateFieldRequest](#articlecreatefieldrequest-schema)<br> |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 201 | 足したタグ | **application/json**: [Article.Field](#articlefield-schema)<br> |
| 400 | 名前がないか、長すぎるか、使えない文字がある | **application/json**: [Common.Error](#commonerror-schema)<br> |
| 409 | 同じ名前のタグがある。全角と半角、大文字と小文字、空白の違いは同じとみなす。除外したタグも含む | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [PATCH] /api/v1/article/managed_fields/{id}
タグの名前を変えるか、除外するか、戻す。付いている記事との対応は変えない。除外したタグは、記事と絞り込みに出さず、LLM が書いても付けない。タブからも外し、戻してもタブには戻さない

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| id | path | 変えるタグの ID | Yes | long |

#### Request Body

| Required | Schema |
| -------- | ------ |
|  Yes | **application/json**: [Article.UpdateFieldRequest](#articleupdatefieldrequest-schema)<br> |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 変えたあとのタグ | **application/json**: [Article.Field](#articlefield-schema)<br> |
| 400 | 名前がないか、長すぎるか、使えない文字がある | **application/json**: [Common.Error](#commonerror-schema)<br> |
| 404 | タグがない | **application/json**: [Common.Error](#commonerror-schema)<br> |
| 409 | 同じ名前のタグがほかにある。全角と半角、大文字と小文字、空白の違いは同じとみなす。除外したタグも含む | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/saved_articles
「あとで読む」に取っておいた記事を、取っておいた日時の新しい順に返す

#### Parameters

| Name | Located in | Description | Required | Schema | Explode |
| ---- | ---------- | ----------- | -------- | ------ | ------- |
| cursor | query | 前の応答の next_cursor。省略すると先頭から返す | No | string | No |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 取っておいた記事 | **application/json**: [Article.SavedArticleList](#articlesavedarticlelist-schema)<br> |
| 400 | cursor の値が正しくない | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [PUT] /api/v1/article/saved_articles/{article_id}
記事を「あとで読む」に取っておく。取っておいた記事なら何も変えず、並びも変わらない

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| article_id | path | 取っておく記事の ID | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 204 | 取っておいた |  |
| 404 | 記事がない | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [DELETE] /api/v1/article/saved_articles/{article_id}
記事を「あとで読む」から外す。取っておいていない記事なら何も変えない

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| article_id | path | 外す記事の ID | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 204 | 外した |  |
| 404 | 記事がない | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/article/tabs
利用者が作ったタブを返す

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | すべてのタブ | **application/json**: [Article.TabList](#articletablist-schema)<br> |

### [PUT] /api/v1/article/tabs
タブの名前、順番、中身を、まとめて変える。渡さなかったタグと情報源はタブから外し、渡さなかったタブは消す

#### Request Body

| Required | Schema |
| -------- | ------ |
|  Yes | **application/json**: [Article.UpdateTabsRequest](#articleupdatetabsrequest-schema)<br> |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 変えたあとのすべてのタブ | **application/json**: [Article.TabList](#articletablist-schema)<br> |
| 400 | tabs がないか、名前がないか、長すぎるか、使えない文字があるか、同じ ID が2つあるか、除外したタグか、ないタブ、タグ、情報源が入っている | **application/json**: [Common.Error](#commonerror-schema)<br> |

---
## Feedback
記事への反応を記録し、既読と未読を切り替える

### [POST] /api/v1/feedback/reactions
記事への反応を1件足す。前の反応は上書きしない。opened と read で既読に、unread で未読になる

#### Request Body

| Required | Schema |
| -------- | ------ |
|  Yes | **application/json**: [Feedback.CreateReactionRequest](#feedbackcreatereactionrequest-schema)<br> |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 201 | 足した反応 | **application/json**: [Feedback.Reaction](#feedbackreaction-schema)<br> |
| 400 | kind がないか、使えない値 | **application/json**: [Common.Error](#commonerror-schema)<br> |
| 404 | 記事がない | **application/json**: [Common.Error](#commonerror-schema)<br> |

---
## Source
情報源を登録、変更、削除し、取得する。登録や変更の前に、試し取得で確かめる。記事を取り込まないサイトを決める

### [GET] /api/v1/source/excluded_sites
除外するサイトをすべて返す

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 登録した除外するサイト | **application/json**: [Source.ExcludedSiteList](#sourceexcludedsitelist-schema)<br> |

### [POST] /api/v1/source/excluded_sites
除外するサイトを登録し、すでにあるそのサイトの記事を、その反応と一緒に消す。消した記事は戻せない。「あとで読む」に取っておいた記事と、ほかの情報源にも載った記事も含む。登録したあとは、どの情報源に載っても取り込まない

#### Request Body

| Required | Schema |
| -------- | ------ |
|  Yes | **application/json**: [Source.CreateExcludedSiteRequest](#sourcecreateexcludedsiterequest-schema)<br> |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 201 | 登録した除外するサイト | **application/json**: [Source.ExcludedSite](#sourceexcludedsite-schema)<br> |
| 400 | ドメインの形が正しくない | **application/json**: [Common.Error](#commonerror-schema)<br> |
| 409 | 同じドメインが登録済み | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/source/excluded_sites/deletion_preview
登録すると消える記事の件数を返す。何も登録せず、何も消さない

#### Parameters

| Name | Located in | Description | Required | Schema | Explode |
| ---- | ---------- | ----------- | -------- | ------ | ------- |
| domain | query |  | Yes | [Source.SiteDomain](#sourcesitedomain-schema) | No |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 登録するドメインと、消える記事の件数 | **application/json**: [Source.ExcludedSiteDeletionPreview](#sourceexcludedsitedeletionpreview-schema)<br> |
| 400 | ドメインの形が正しくないか、すでに登録済み | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [DELETE] /api/v1/source/excluded_sites/{id}
サイトの除外を外す。次の取得から、また記事を取り込む。登録したときに消した記事は戻さない

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| id | path | 外す除外するサイトの ID | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 204 | 外した |  |
| 404 | 除外するサイトがない | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [POST] /api/v1/source/opml_imports
OPML ファイルに書かれた RSS と Atom のフィードを、情報源としてまとめて登録し、1分以内に取得のジョブを入れる。フォルダの入れ子は無視する。設定は、情報源の登録の既定値にする。登録済みの URL と値の正しくないフィードは飛ばし、残りを登録する

#### Request Body

| Required | Schema |
| -------- | ------ |
|  Yes | **application/json**: [Source.CreateOpmlImportRequest](#sourcecreateopmlimportrequest-schema)<br> |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 登録した件数と、飛ばしたフィード。1件も登録しなかったときも含む | **application/json**: [Source.OpmlImport](#sourceopmlimport-schema)<br> |
| 400 | OPML として読めないか、フィードがないか、大きさか件数の上限を超えている。1件も登録しない | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/source/sources
情報源をすべて返す

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 登録した情報源 | **application/json**: [Source.SourceList](#sourcesourcelist-schema)<br> |

### [POST] /api/v1/source/sources
情報源を登録し、有効なら1分以内に取得のジョブを入れる。URL の先が RSS か Atom かは確かめない

#### Request Body

| Required | Schema |
| -------- | ------ |
|  Yes | **application/json**: [Source.CreateSourceRequest](#sourcecreatesourcerequest-schema)<br> |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 201 | 登録した情報源 | **application/json**: [Source.Source](#sourcesource-schema)<br> |
| 400 | 必須の項目がないか、値が正しくないか、取得方法に合わない項目がある | **application/json**: [Common.Error](#commonerror-schema)<br> |
| 409 | 同じ URL か、同じ検索の条件が登録済み | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/source/sources/{id}
情報源の設定と、取得の状況を返す

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| id | path | 読む情報源の ID | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 指定した情報源 | **application/json**: [Source.Source](#sourcesource-schema)<br> |
| 404 | 情報源がない | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [PATCH] /api/v1/source/sources/{id}
情報源の設定を変える。休止と再開にも使う

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| id | path | 変える情報源の ID | Yes | long |

#### Request Body

| Required | Schema |
| -------- | ------ |
|  Yes | **application/json**: [Source.UpdateSourceRequest](#sourceupdatesourcerequest-schema)<br> |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 変えたあとの情報源 | **application/json**: [Source.Source](#sourcesource-schema)<br> |
| 400 | 値が正しくないか、取得方法を変えようとしたか、取得方法に合わない項目がある | **application/json**: [Common.Error](#commonerror-schema)<br> |
| 404 | 情報源がない | **application/json**: [Common.Error](#commonerror-schema)<br> |
| 409 | 同じ URL か、同じ検索の条件が登録済み | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [DELETE] /api/v1/source/sources/{id}
情報源を削除する。取り消せない。この情報源だけから集めた記事も、その反応と一緒に消す。「あとで読む」に取っておいた記事も含む

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| id | path | 削除する情報源の ID | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 204 | 削除した |  |
| 404 | 情報源がない | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/source/sources/{id}/deletion_preview
削除すると一緒に消える記事と、残る記事の件数を返す。何も消さない

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| id | path | 削除の影響を調べる情報源の ID | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 消える記事と残る記事の件数 | **application/json**: [Source.DeletionPreview](#sourcedeletionpreview-schema)<br> |
| 404 | 情報源がない | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [POST] /api/v1/source/sources/{id}/fetch
次回の予定を待たずに取得を始める。取得を待っているか取得中なら、何もしない

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| id | path | 取得する情報源の ID | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 202 | 取得を受け付けた情報源。取得の結果はまだ入っていない | **application/json**: [Source.Source](#sourcesource-schema)<br> |
| 400 | 情報源が休止中 | **application/json**: [Common.Error](#commonerror-schema)<br> |
| 404 | 情報源がない | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [POST] /api/v1/source/trial_fetches
URL か Hacker News の検索を試しに取得する。取得は非同期に行うので、結果は返した id で読む

#### Request Body

| Required | Schema |
| -------- | ------ |
|  Yes | **application/json**: [Source.CreateTrialFetchRequest](#sourcecreatetrialfetchrequest-schema)<br> |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 202 | 受け付けた試し取得。まだ終わっていない | **application/json**: [Source.TrialFetch](#sourcetrialfetch-schema)<br> |
| 400 | 必須の項目がないか、値が正しくないか、取得方法に合わない項目がある | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/source/trial_fetches/{id}
試し取得の状況と結果を返す。作ってから1日で消える

#### Parameters

| Name | Located in | Description | Required | Schema |
| ---- | ---------- | ----------- | -------- | ------ |
| id | path | 試し取得を始めたときに返した id | Yes | long |

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 試し取得の状況と結果 | **application/json**: [Source.TrialFetch](#sourcetrialfetch-schema)<br> |
| 404 | 試し取得がないか、1日を過ぎて消えた | **application/json**: [Common.Error](#commonerror-schema)<br> |

### [GET] /api/v1/source/unreadable_sites
記事のページを読めずにあきらめた記事があるサイトを返す

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | 読めなかったサイトと、記事の件数 | **application/json**: [Source.UnreadableSiteList](#sourceunreadablesitelist-schema)<br> |

---
## Status
DB、worker、紙面が動いているかを確かめる

### [GET] /api/v1/status
DB に接続できるか、worker が動いているか、紙面を組めたか、LLM をどれだけ使ったかを返す

#### Responses

| Code | Description | Schema |
| ---- | ----------- | ------ |
| 200 | DB に接続できたときの稼働状況 | **application/json**: [Status.Status](#statusstatus-schema)<br> |
| 503 | DB に接続できない。database は unavailable で、ほかの項目は null | **application/json**: [Status.Status](#statusstatus-schema)<br> |

---
### Schemas

#### Article.Article Schema

同じ URL の掲載を1つに束ねた記事

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long | 記事の ID。記事1件、既読、「あとで読む」、サムネイルの API に渡す | Yes |
| title | string | 元の題名。最後に取得したときのもの | Yes |
| url | string or null | 元のページの URL。null は URL のない記事 | Yes |
| excerpt | string or null | 冒頭の文章。タグを除いたテキストで、200文字を超える分は切って「…」を付ける。null は取れていない | Yes |
| digest | [Article.ArticleDigest](#articlearticledigest-schema) or null | LLM が書いた要点と、訳した題名。null は、まだ書いていないか、どちらもない | Yes |
| fields | [ [Article.Field](#articlefield-schema) ] | LLM が付けた、何についての記事かを表すタグ。最も当てはまる順に2つまで。空は、まだ付けていないか、決められない | Yes |
| thumbnail_url | string or null | サムネイルのパス。null は画像がない | Yes |
| published_at | dateTime or null | 相手サイトが示した公開日時。間違っていることもある。null は不明 | Yes |
| posted_at | dateTime | 新着順の並びに使う日時。公開日時が不明か、curio が初めて見た日時より後なら、初めて見た日時 | Yes |
| read | boolean | 最後の反応が opened か read か。反応がなければ false | Yes |
| saved | boolean | 「あとで読む」に取っておいているか。既読とは関係しない | Yes |
| sources | [ [Article.ArticleSource](#articlearticlesource-schema) ] | この記事を載せた情報源。先に載せた順 | Yes |
| social_counts | [ [Article.ArticleSocialCount](#articlearticlesocialcount-schema) ] | 種類ごとに1つまでの、いいねやブックマークの数。enum の値の順。空は、まだ受け取っていないか、数のない記事 | Yes |

#### Article.ArticleDetail Schema

本文つきの記事

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long | 記事の ID。記事1件、既読、「あとで読む」、サムネイルの API に渡す | Yes |
| title | string | 元の題名。最後に取得したときのもの | Yes |
| url | string or null | 元のページの URL。null は URL のない記事 | Yes |
| excerpt | string or null | 冒頭の文章。タグを除いたテキストで、200文字を超える分は切って「…」を付ける。null は取れていない | Yes |
| digest | [Article.ArticleDigest](#articlearticledigest-schema) or null | LLM が書いた要点と、訳した題名。null は、まだ書いていないか、どちらもない | Yes |
| fields | [ [Article.Field](#articlefield-schema) ] | LLM が付けた、何についての記事かを表すタグ。最も当てはまる順に2つまで。空は、まだ付けていないか、決められない | Yes |
| thumbnail_url | string or null | サムネイルのパス。null は画像がない | Yes |
| published_at | dateTime or null | 相手サイトが示した公開日時。間違っていることもある。null は不明 | Yes |
| posted_at | dateTime | 新着順の並びに使う日時。公開日時が不明か、curio が初めて見た日時より後なら、初めて見た日時 | Yes |
| read | boolean | 最後の反応が opened か read か。反応がなければ false | Yes |
| saved | boolean | 「あとで読む」に取っておいているか。既読とは関係しない | Yes |
| sources | [ [Article.ArticleSource](#articlearticlesource-schema) ] | この記事を載せた情報源。先に載せた順 | Yes |
| social_counts | [ [Article.ArticleSocialCount](#articlearticlesocialcount-schema) ] | 種類ごとに1つまでの、いいねやブックマークの数。enum の値の順。空は、まだ受け取っていないか、数のない記事 | Yes |
| body | string or null | 記事を読む画面に出す本文。取得した応答の本文と記事のページの本文のうち、文字が多いほう。許可したタグと属性だけで組み立てた HTML で、リンクと画像の URL は http か https だけ。タグを除いて20,000文字まで。null は、本文を取れていないか、短くて要約と見分けられないか、HTML を残す前に取得した | Yes |
| body_truncated | boolean | 本文が長く、20,000文字で切ったか | Yes |

#### Article.ArticleDetailedDigest Schema

LLM が本文から書いた詳しい要点と、その状況。available の false は、本文がないか短い

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| available | boolean | 頼めるか。false は、本文が条件に合わない | Yes |
| status | [Article.ArticleReadingAidStatus](#articlearticlereadingaidstatus-schema) or null | null は、頼んでいないか、頼んだあとに本文が変わった | Yes |
| error | string or null | 書けなかった理由。null は失敗していない | Yes |
| points | [ string ] | 何が書いてあるか。3〜5個。空は書き終えていない | Yes |
| novelty | string or null | 何が新しいか。null は、書き終えていないか、記事に書かれていない | Yes |
| terms | [ [Article.ArticleTerm](#articlearticleterm-schema) ] | 前提になる言葉の補足。3個まで。空は、書き終えていないか、補足する言葉がない | Yes |

#### Article.ArticleDigest Schema

LLM が書いた要点と、日本語に訳した題名

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| title | string or null | 日本語に訳した題名。null は、元の題名が日本語か、訳さずに残す題名 | Yes |
| summary | string or null | 何が書いてあるかを、LLM が日本語の短い文章にまとめたもの。null は、材料が足りずに書けない | Yes |

#### Article.ArticleList Schema

条件に合う記事の、1回分

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| articles | [ [Article.FoundArticle](#articlefoundarticle-schema) ] | posted_at の新しい順。50件まで | Yes |
| next_cursor | string or null | 続きを読むときに cursor に渡す値。null は続きがない | Yes |

#### Article.ArticleReadingAid Schema

日本語訳と詳しい要点に共通の状況

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| available | boolean | 頼めるか。false は、本文が条件に合わない | Yes |
| status | [Article.ArticleReadingAidStatus](#articlearticlereadingaidstatus-schema) or null | null は、頼んでいないか、頼んだあとに本文が変わった | Yes |
| error | string or null | 書けなかった理由。null は失敗していない | Yes |

#### Article.ArticleReadingAidStatus Schema

queued は順番待ち、running は書いている途中、succeeded は書き終えた、failed は書けなかった

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Article.ArticleReadingAidStatus | string, <br>**Available values:** "queued", "running", "succeeded", "failed" | queued は順番待ち、running は書いている途中、succeeded は書き終えた、failed は書けなかった |  |

#### Article.ArticleSocialCount Schema

記事に相手のサービスで付いた、いいねやブックマークの数

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| kind | [Article.ArticleSocialCountKind](#articlearticlesocialcountkind-schema) | どのサービスの、何の数か | Yes |
| count | integer | 最後に受け取った数。見つけてから7日を過ぎた記事などでは、いまの数と違うことがある | Yes |

#### Article.ArticleSocialCountKind Schema

zenn_like は Zenn のいいね、qiita_like は Qiita のいいね、hatena_bookmark は、はてなブックマークの数、hacker_news_point は Hacker News のポイント

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Article.ArticleSocialCountKind | string, <br>**Available values:** "zenn_like", "qiita_like", "hatena_bookmark", "hacker_news_point" | zenn_like は Zenn のいいね、qiita_like は Qiita のいいね、hatena_bookmark は、はてなブックマークの数、hacker_news_point は Hacker News のポイント |  |

#### Article.ArticleSource Schema

記事を載せた情報源

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long | 情報源の ID。記事の一覧の source_id に渡せる | Yes |
| name | string | 利用者が付けた名前 | Yes |

#### Article.ArticleTerm Schema

本文に出てくる言葉の補足

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| term | string | 本文にある表記のままの言葉 | Yes |
| description | string | 言葉の短い説明 | Yes |

#### Article.ArticleTranslation Schema

LLM が日本語に訳した記事の本文と、その状況。available の false は、本文がないか、日本語の記事

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| available | boolean | 頼めるか。false は、本文が条件に合わない | Yes |
| status | [Article.ArticleReadingAidStatus](#articlearticlereadingaidstatus-schema) or null | null は、頼んでいないか、頼んだあとに本文が変わった | Yes |
| error | string or null | 書けなかった理由。null は失敗していない | Yes |
| body | string or null | 訳した本文。タグの並びは原文と同じ。null は書き終えていない | Yes |

#### Article.CreateEditionRecompositionRequest Schema

組み直しの始め方

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| issued_on | date | 組む紙面の日付。日本時間の今日まで。今日は朝6時を過ぎてから指定できる | Yes |

#### Article.CreateFieldRequest Schema

タグの追加

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| name | string | タグの名前。前後の空白を除き、続く空白を1つにして、20文字まで | Yes |

#### Article.Edition Schema

1日分の紙面。LLM が候補の重要度を判断し、話題に分けて組む

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| issued_on | date | 紙面の日付。日本時間 | Yes |
| previous_issued_on | date or null | 1つ前の紙面の日付。紙面のない日は飛ばす。null は前の紙面がない | Yes |
| next_issued_on | date or null | 1つ後の紙面の日付。紙面のない日は飛ばす。null は後の紙面がない | Yes |
| topics | [ [Article.EditionTopic](#articleeditiontopic-schema) ] | 載せた話題。一面（ない日もある）、主な話題、その他の話題の順で、その中では重要な順 | Yes |

#### Article.EditionCandidateList Schema

手動で組むときの、紙面の候補

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| articles | [ [Article.Article](#articlearticle-schema) ] | LLM に渡す記事。posted_at の新しい順。60件まで | Yes |
| omitted_count | integer | 候補が多すぎて、LLM に渡さない記事の件数 | Yes |

#### Article.EditionFieldSetting Schema

紙面の重要度を判断するときに重視するタグ。names が空なら、LLM が候補の記事から読み取る

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| names | [ string ] | 画面で指定したタグの名前。足した順。記事に付けるタグとは別に持ち、記事のタグが一覧から外れても残る。空は指定していない | Yes |

#### Article.EditionList Schema

組み終えた紙面の、1回分

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| editions | [ [Article.EditionSummary](#articleeditionsummary-schema) ] | 組み終えた紙面。issued_on の新しい順。50件まで | Yes |
| next_cursor | string or null | 続きを読むときに cursor に渡す値。null は続きがない | Yes |

#### Article.EditionRecomposition Schema

日付を指定した、紙面の手動の組み直し

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long | 組み直しの ID。受け付けた順に増える | Yes |
| issued_on | date | 組む紙面の日付。日本時間 | Yes |
| status | [Article.EditionRecompositionStatus](#articleeditionrecompositionstatus-schema) |  | Yes |
| error | string or null | 組めなかった理由。null は失敗していない | Yes |
| created_at | dateTime | 組み直しを受け付けた日時 | Yes |

#### Article.EditionRecompositionList Schema

組み直しの状況と、今日の残りの回数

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

紙面のうち、日付と先頭の話題

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| issued_on | date | 紙面の日付。日本時間 | Yes |
| topics | [ [Article.EditionTopicSummary](#articleeditiontopicsummary-schema) ] | 先頭の話題から5件まで。紙面の順。空は話題がない | Yes |
| lead_article | [Article.Article](#articlearticle-schema) or null | 先頭の話題の代表の記事。null は話題がない | Yes |

#### Article.EditionTopic Schema

紙面に載せた話題。同じ出来事や連載の記事を1つにまとめる

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long | 話題の ID。紙面を組み直すと変わる | Yes |
| section | [Article.EditionSection](#articleeditionsection-schema) |  | Yes |
| headline | string | LLM が書いた見出し | Yes |
| summary | string or null | LLM が書いた要約。null はその他の話題 | Yes |
| reason | string or null | LLM が書いた、重要と見た理由。null はその他の話題 | Yes |
| articles | [ [Article.Article](#articlearticle-schema) ] | 話題にまとめた記事。先頭が代表の記事で、1件以上ある | Yes |

#### Article.EditionTopicSummary Schema

話題のうち、見出しまでの項目

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long | 話題の ID。紙面を組み直すと変わる | Yes |
| section | [Article.EditionSection](#articleeditionsection-schema) |  | Yes |
| headline | string | LLM が書いた見出し | Yes |

#### Article.Field Schema

記事が何についてのものかを表すタグ

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long | タグの ID。記事の一覧の field_id に渡せる | Yes |
| name | string | LLM が最初に書いたとおりの名前か、利用者が付けた名前 | Yes |

#### Article.FieldList Schema

記事の絞り込みに使うタグ

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| fields | [ [Article.Field](#articlefield-schema) ] | 公開から30日以内の記事に付いたか、足してから30日以内のタグ。除外したタグは入らない。名前の順 | Yes |

#### Article.FieldTabSetting Schema

「すべての記事」のタブに出すタグ。先頭の「すべて」のタブは含まない

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| fields | [ [Article.Field](#articlefield-schema) ] | タブに出す順。最近の記事に付いていないタグも入る。空は指定していない | Yes |

#### Article.FoundArticle Schema

条件に合う記事

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long | 記事の ID。記事1件、既読、「あとで読む」、サムネイルの API に渡す | Yes |
| title | string | 元の題名。最後に取得したときのもの | Yes |
| url | string or null | 元のページの URL。null は URL のない記事 | Yes |
| excerpt | string or null | 冒頭の文章。タグを除いたテキストで、200文字を超える分は切って「…」を付ける。null は取れていない | Yes |
| digest | [Article.ArticleDigest](#articlearticledigest-schema) or null | LLM が書いた要点と、訳した題名。null は、まだ書いていないか、どちらもない | Yes |
| fields | [ [Article.Field](#articlefield-schema) ] | LLM が付けた、何についての記事かを表すタグ。最も当てはまる順に2つまで。空は、まだ付けていないか、決められない | Yes |
| thumbnail_url | string or null | サムネイルのパス。null は画像がない | Yes |
| published_at | dateTime or null | 相手サイトが示した公開日時。間違っていることもある。null は不明 | Yes |
| posted_at | dateTime | 新着順の並びに使う日時。公開日時が不明か、curio が初めて見た日時より後なら、初めて見た日時 | Yes |
| read | boolean | 最後の反応が opened か read か。反応がなければ false | Yes |
| saved | boolean | 「あとで読む」に取っておいているか。既読とは関係しない | Yes |
| sources | [ [Article.ArticleSource](#articlearticlesource-schema) ] | この記事を載せた情報源。先に載せた順 | Yes |
| social_counts | [ [Article.ArticleSocialCount](#articlearticlesocialcount-schema) ] | 種類ごとに1つまでの、いいねやブックマークの数。enum の値の順。空は、まだ受け取っていないか、数のない記事 | Yes |
| match_excerpt | string or null | query の言葉のうち、題名、訳した題名、要点（要点がなければ冒頭の文章）のどれにもない最初の1つの前後を、取得した応答にあった本文から抜き出した100文字までのテキスト。本文になければ、冒頭の文章から抜き出す。続きがある側に「…」を付ける。null は、query がないか、すべての言葉が題名か要点か冒頭の文章にある | Yes |

#### Article.LatestEdition Schema

最新の紙面

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| edition | [Article.Edition](#articleedition-schema) or null | 組み終えた紙面のうち、最も新しいもの。null は、組み終えた紙面がまだない | Yes |

#### Article.ManagedField Schema

利用者が管理するタグ

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long | タグの ID。記事の一覧の field_id に渡せる | Yes |
| name | string | LLM が最初に書いたとおりの名前か、利用者が付けた名前 | Yes |
| active | boolean | LLM が選び、絞り込みの選択肢に出るタグか | Yes |
| excluded | boolean | 利用者が除外したタグか。true なら、active はいつも false | Yes |
| article_count | integer | 付いている記事の数。公開から30日を過ぎた記事も数える | Yes |

#### Article.ManagedFieldList Schema

利用者が管理するタグの一覧

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| fields | [ [Article.ManagedField](#articlemanagedfield-schema) ] | すべてのタグ。名前の順 | Yes |

#### Article.SavedArticleList Schema

「あとで読む」に取っておいた記事の、1回分

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| articles | [ [Article.Article](#articlearticle-schema) ] | 取っておいた日時の新しい順。50件まで | Yes |
| next_cursor | string or null | 続きを読むときに cursor に渡す値。null は続きがない | Yes |

#### Article.Tab Schema

名前を付けた記事の集まり。選んだタグか情報源の、どれかに当たる記事が入る

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long | タブの ID。記事の一覧の tab_id に渡せる。名前、順番、中身を変えても変わらない | Yes |
| name | string | 利用者が付けた名前。ほかのタブと同じこともある | Yes |
| fields | [ [Article.Field](#articlefield-schema) ] | 選んだタグ。名前の順。除外したタグは入らない | Yes |
| sources | [ [Article.ArticleSource](#articlearticlesource-schema) ] | 選んだ情報源。登録した順 | Yes |

#### Article.TabInput Schema

保存するタブ

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long or null | いまあるタブの ID。null なら新しく作る | Yes |
| name | string | タブの名前。前後の空白を除き、続く空白を1つにして、20文字まで | Yes |
| field_ids | [ long ] | 選ぶタグの ID。同じ ID は2つ入れられない。空なら、タグでは記事を入れない | Yes |
| source_ids | [ long ] | 選ぶ情報源の ID。同じ ID は2つ入れられない。空なら、情報源では記事を入れない | Yes |

#### Article.TabList Schema

利用者が作ったタブの一覧

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| tabs | [ [Article.Tab](#articletab-schema) ] | すべてのタブ。利用者が並べた順。先頭に出す「すべて」は含まない | Yes |

#### Article.UpdateEditionFieldSettingRequest Schema

重視するタグの変更

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| names | [ string ] | 画面で指定するタグの名前をすべて並べたもの。1つ20文字まで、全部で10個まで。すでに指定してある名前だけなら、超えていても残せる。前後の空白を除き、続く空白と改行は1つの空白にし、空の名前は除く。全角と半角、大文字と小文字、空白だけが違う名前は、先のものだけを残す。空の配列なら、画面での指定をやめる | Yes |

#### Article.UpdateFieldRequest Schema

タグの変更。渡した項目だけを変える

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| name | string | 新しい名前。前後の空白を除き、続く空白を1つにして、20文字まで | No |
| excluded | boolean | true なら除外し、false なら戻す | No |

#### Article.UpdateFieldTabSettingRequest Schema

タブに出すタグの変更

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| field_ids | [ long ] | タブに出すタグの ID を、出す順にすべて並べたもの。同じ ID は2つ入れられない。空の配列なら、指定をやめる | Yes |

#### Article.UpdateTabsRequest Schema

タブの変更

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| tabs | [ [Article.TabInput](#articletabinput-schema) ] | 残すタブと新しいタブを、出す順にすべて並べたもの。同じ ID は2つ入れられない | Yes |

#### Common.Error Schema

失敗したときの応答

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| error | [Common.ErrorDetail](#commonerrordetail-schema) |  | Yes |

#### Common.ErrorDetail Schema

エラーの内容

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| code | integer | HTTP ステータスと同じ値 | Yes |
| message | string | 利用者に見せる日本語の文言 | Yes |
| details | [  ] | いつも空 | Yes |

#### Feedback.CreateReactionRequest Schema

記録する反応

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| article_id | long | 反応を付ける記事の ID | Yes |
| kind | [Feedback.ReactionKind](#feedbackreactionkind-schema) |  | Yes |

#### Feedback.Reaction Schema

記録した反応

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long | 反応の ID。記録するたびに新しくなる | Yes |
| article_id | long | 反応を付けた記事の ID | Yes |
| kind | [Feedback.ReactionKind](#feedbackreactionkind-schema) |  | Yes |
| created_at | dateTime | 反応を記録した日時 | Yes |

#### Feedback.ReactionKind Schema

opened は記事を開いた、read は開かずに既読にした、unread は未読に戻した

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Feedback.ReactionKind | string, <br>**Available values:** "opened", "read", "unread" | opened は記事を開いた、read は開かずに既読にした、unread は未読に戻した |  |

#### Source.CreateExcludedSiteRequest Schema

登録する除外するサイト

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| domain | [Source.SiteDomain](#sourcesitedomain-schema) |  | Yes |

#### Source.CreateOpmlImportRequest Schema

取り込む OPML ファイル

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| opml | string | OPML ファイルの中身。UTF-8 で500KBまで、フィードは300件まで。文書型宣言は含められない | Yes |

#### Source.CreateSourceRequest Schema

登録する情報源の設定

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| name | [Source.SourceName](#sourcesourcename-schema) |  | Yes |
| fetch_method | [Source.FetchMethod](#sourcefetchmethod-schema) | 取得方法。url、link_selector、search_query、search_attribute、min_points のどれを使うかが決まる | No |
| url | [Source.FeedUrl](#sourcefeedurl-schema) | 取得する URL。rss と html では必須。hacker_news では指定できない | No |
| link_selector | [Source.LinkSelector](#sourcelinkselector-schema) | 一覧のページにある、記事へのリンクのセレクター。html では必須。ほかでは指定できない | No |
| search_query | [Source.SearchQuery](#sourcesearchquery-schema) or null | 投稿を探す検索語。hacker_news でだけ指定できる。null は、検索語で絞らず、ポイントの下限を満たすすべての投稿 | No |
| search_attribute | [Source.SearchAttribute](#sourcesearchattribute-schema) | 検索語を探す場所。hacker_news でだけ指定できる。hacker_news で省略すると title | No |
| min_points | [Source.MinPoints](#sourceminpoints-schema) | 投稿のポイントの下限。hacker_news では必須。ほかでは指定できない | No |
| fetch_interval_minutes | integer, <br>**Default:** null or null | 取得間隔（分）。null は投稿頻度から自動で決める | No |
| enabled | boolean, <br>**Default:** true | false は、休止中のまま登録する | No |
| read_article_pages | boolean, <br>**Default:** true | 取得した応答で足りないときに、記事のページも読んで冒頭の文章、画像、本文を補うか | No |
| trending | boolean, <br>**Default:** false | 話題になってから記事が載る、トレンドの情報源か。true では、公開から24時間を過ぎた記事も、この情報源で見つけてから24時間以内なら紙面の候補にする。最初の取得で見つけた記事は除く | No |

#### Source.CreateTrialFetchRequest Schema

試しに取得する対象

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| fetch_method | [Source.FetchMethod](#sourcefetchmethod-schema) | 取得方法。url、link_selector、search_query、search_attribute、min_points のどれを使うかが決まる | No |
| url | [Source.FeedUrl](#sourcefeedurl-schema) | 取得する URL。rss と html では必須。hacker_news では指定できない | No |
| link_selector | [Source.LinkSelector](#sourcelinkselector-schema) | 一覧のページにある、記事へのリンクのセレクター。html では必須。ほかでは指定できない | No |
| search_query | [Source.SearchQuery](#sourcesearchquery-schema) or null | 投稿を探す検索語。hacker_news でだけ指定できる。null は、検索語で絞らず、ポイントの下限を満たすすべての投稿 | No |
| search_attribute | [Source.SearchAttribute](#sourcesearchattribute-schema) | 検索語を探す場所。hacker_news でだけ指定できる。hacker_news で省略すると title | No |
| min_points | [Source.MinPoints](#sourceminpoints-schema) | 投稿のポイントの下限。hacker_news では必須。ほかでは指定できない | No |

#### Source.DeletionPreview Schema

情報源を削除したときに、一緒に消える記事と残る記事の件数

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| deleted_article_count | integer | 一緒に消える記事の件数。この情報源だけから集めた記事 | Yes |
| deleted_saved_article_count | integer | 一緒に消える記事のうち、「あとで読む」に取っておいた記事の件数 | Yes |
| kept_article_count | integer | 残る記事の件数。ほかの情報源にも載った記事 | Yes |

#### Source.ExcludedSite Schema

記事を取り込まないサイト

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long | 除外するサイトの ID | Yes |
| domain | string | ドメイン。サブドメインも含めて、記事の URL のホスト名に当てはめる | Yes |

#### Source.ExcludedSiteDeletionPreview Schema

除外するサイトを登録したときに消える記事の件数

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| domain | string | 登録するドメイン。渡した値から取り出したもの | Yes |
| deleted_article_count | integer | 消える記事の件数。ほかの情報源にも載った記事も含む | Yes |
| deleted_saved_article_count | integer | 消える記事のうち、「あとで読む」に取っておいた記事の件数 | Yes |

#### Source.ExcludedSiteList Schema

登録したすべての除外するサイト

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| excluded_sites | [ [Source.ExcludedSite](#sourceexcludedsite-schema) ] | ドメインの順 | Yes |

#### Source.FeedUrl Schema

http か https の URL。ユーザー名とパスワードは含められない。フラグメントは除いて保存する

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Source.FeedUrl | string | http か https の URL。ユーザー名とパスワードは含められない。フラグメントは除いて保存する |  |

#### Source.FetchMethod Schema

取得方法。rss は RSS と Atom、html は記事の一覧の Web ページ、hacker_news は Hacker News の投稿の検索

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Source.FetchMethod | string, <br>**Available values:** "rss", "html", "hacker_news" | 取得方法。rss は RSS と Atom、html は記事の一覧の Web ページ、hacker_news は Hacker News の投稿の検索 |  |

#### Source.LinkSelector Schema

a 要素に当てはまる CSS セレクター。前後の空白を除いて保存する

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Source.LinkSelector | string | a 要素に当てはまる CSS セレクター。前後の空白を除いて保存する |  |

#### Source.MinPoints Schema

投稿のポイントの下限

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Source.MinPoints | integer | 投稿のポイントの下限 |  |

#### Source.OpmlImport Schema

OPML ファイルを取り込んだ結果

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| imported_count | integer | 情報源に登録した件数 | Yes |
| skipped | [ [Source.SkippedFeed](#sourceskippedfeed-schema) ] | 飛ばしたフィード。ファイルに書かれた順 | Yes |

#### Source.SearchAttribute Schema

検索語を探す場所。title は投稿の題名、url は投稿のリンク先の URL。検索語がなければ使わない

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Source.SearchAttribute | string, <br>**Available values:** "title", "url" | 検索語を探す場所。title は投稿の題名、url は投稿のリンク先の URL。検索語がなければ使わない |  |

#### Source.SearchQuery Schema

投稿を探す検索語。前後の空白を除いて保存する。空白で区切るとすべての語、"" で囲むと語の並び、語の前に - を付けると除外

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Source.SearchQuery | string | 投稿を探す検索語。前後の空白を除いて保存する。空白で区切るとすべての語、"" で囲むと語の並び、語の前に - を付けると除外 |  |

#### Source.SiteDomain Schema

ドメインか URL。URL は、ホスト名だけを使う。小文字にし、先頭の「www.」と末尾の「.」を除いて保存する。X のポストの URL は x.com に揃えて保存しているので、twitter.com は x.com にする

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Source.SiteDomain | string | ドメインか URL。URL は、ホスト名だけを使う。小文字にし、先頭の「www.」と末尾の「.」を除いて保存する。X のポストの URL は x.com に揃えて保存しているので、twitter.com は x.com にする |  |

#### Source.SkippedFeed Schema

OPML ファイルのフィードのうち、情報源に登録しなかったもの

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| name | string | ファイルに書かれた名前。text 属性の値で、なければ title 属性の値。どちらもなければ空 | Yes |
| url | string | ファイルに書かれた URL。空のこともある | Yes |
| reason | string | 飛ばした理由。利用者に見せる日本語の文言 | Yes |

#### Source.Source Schema

情報源の設定と、いまの取得の状況

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long | 情報源の ID。登録した順に増える | Yes |
| name | string | 利用者が付けた名前 | Yes |
| fetch_method | [Source.FetchMethod](#sourcefetchmethod-schema) |  | Yes |
| url | string | 取得する URL。html では記事の一覧のページ。hacker_news では、検索の条件から作る | Yes |
| link_selector | [Source.LinkSelector](#sourcelinkselector-schema) or null | 一覧のページにある、記事へのリンクのセレクター。null は html でない | Yes |
| search_query | [Source.SearchQuery](#sourcesearchquery-schema) or null | 投稿を探す検索語。null は、hacker_news でないか、検索語で絞らない | Yes |
| search_attribute | [Source.SearchAttribute](#sourcesearchattribute-schema) | 検索語を探す場所。hacker_news でなければ使わず、title を返す | Yes |
| min_points | [Source.MinPoints](#sourceminpoints-schema) or null | 投稿のポイントの下限。null は hacker_news でない | Yes |
| fetch_interval_minutes | integer or null | 取得間隔（分）。null は投稿頻度から自動で決める | Yes |
| enabled | boolean | false は休止中 | Yes |
| read_article_pages | boolean | 取得した応答で足りないときに、記事のページも読んで冒頭の文章、画像、本文を補うか | Yes |
| trending | boolean | 話題になってから記事が載る、トレンドの情報源か。true では、公開から24時間を過ぎた記事も、この情報源で見つけてから24時間以内なら紙面の候補にする。最初の取得で見つけた記事は除く | Yes |
| fetching | boolean | 取得を待っているか、取得しているか | Yes |
| next_fetch_at | dateTime | 次に取得する予定の時刻。休止中は、再開したときにこの時刻から予定に戻る | Yes |
| last_succeeded_at | dateTime or null | いまの URL で最後に成功した時刻。変更がなかった取得も含む。null は成功したことがない | Yes |
| item_count | integer or null | 最後に読み取れた件数。null は、いまの URL で読み取れたことがない | Yes |
| new_item_count | integer or null | 最後に読み取れた取得での新着の件数。変更がなければ 0。null は、いまの URL で読み取れたことがない | Yes |
| all_items_new | boolean | 最後に読み取れた取得が全件新着で、取りこぼした疑いがあるか | Yes |
| failure_count | integer | 連続で失敗した回数。プロキシの失敗は数えない | Yes |
| last_error | string or null | 最後の取得が失敗した理由。null は失敗していない | Yes |

#### Source.SourceList Schema

登録したすべての情報源

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| sources | [ [Source.Source](#sourcesource-schema) ] | 登録した順。休止中も含む | Yes |

#### Source.SourceName Schema

利用者が付ける名前。前後の空白を除いて保存する

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Source.SourceName | string | 利用者が付ける名前。前後の空白を除いて保存する |  |

#### Source.TrialFetch Schema

登録前の試し取得。情報源と記事は保存しない

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| id | long | 試し取得の ID。結果を読むときに渡す | Yes |
| url | string | 取得する URL。hacker_news では、検索の条件から作る | Yes |
| finished_at | dateTime or null | 取得が終わった日時。失敗したときも入る。null は終わっていない | Yes |
| item_count | integer or null | 読み取れた件数。null は終わっていないか、失敗した | Yes |
| titles | [ string ] | 読み取れた記事の題名。先頭の20件まで | Yes |
| error | string or null | 失敗した理由。null は失敗していない | Yes |

#### Source.UnreadableSite Schema

記事のページを読めずにあきらめた記事があるサイト

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| domain | string | 記事の URL のホスト名。先頭の「www.」は除く | Yes |
| article_count | integer | 記事のページを読めずにあきらめた記事の件数 | Yes |

#### Source.UnreadableSiteList Schema

記事のページを読めずにあきらめた記事がある、すべてのサイト

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| unreadable_sites | [ [Source.UnreadableSite](#sourceunreadablesite-schema) ] | 件数の多い順。同じ件数なら、ドメインの順。除外したサイトは含まない | Yes |

#### Source.UpdateSourceRequest Schema

省略した項目は変えない。取得方法は変えられない。url、link_selector、search_query、search_attribute、min_points を変えると、取得の状況を消し、有効なら1分以内に取得のジョブを入れる

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| name | [Source.SourceName](#sourcesourcename-schema) |  | No |
| url | [Source.FeedUrl](#sourcefeedurl-schema) | 取得する URL。hacker_news では指定できない | No |
| link_selector | [Source.LinkSelector](#sourcelinkselector-schema) | 一覧のページにある、記事へのリンクのセレクター。html でだけ指定できる | No |
| search_query | [Source.SearchQuery](#sourcesearchquery-schema) or null | 投稿を探す検索語。hacker_news でだけ指定できる。null は、検索語で絞らず、ポイントの下限を満たすすべての投稿 | No |
| search_attribute | [Source.SearchAttribute](#sourcesearchattribute-schema) | 検索語を探す場所。hacker_news でだけ指定できる | No |
| min_points | [Source.MinPoints](#sourceminpoints-schema) | 投稿のポイントの下限。hacker_news でだけ指定できる | No |
| fetch_interval_minutes | integer or null | 取得間隔（分）。null は投稿頻度から自動で決める | No |
| enabled | boolean | false は休止する。true にすると、休止前の次回の予定に戻る | No |
| read_article_pages | boolean | 取得した応答で足りないときに、記事のページも読んで冒頭の文章、画像、本文を補うか | No |
| trending | boolean | 話題になってから記事が載る、トレンドの情報源か。true では、公開から24時間を過ぎた記事も、この情報源で見つけてから24時間以内なら紙面の候補にする。最初の取得で見つけた記事は除く | No |

#### Status.DatabaseState Schema

DB に接続できるか。ok は接続できる、unavailable は接続できない

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Status.DatabaseState | string, <br>**Available values:** "ok", "unavailable" | DB に接続できるか。ok は接続できる、unavailable は接続できない |  |

#### Status.EditionState Schema

紙面を組む状況

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| issued_on | date | 紙面の日付。日本時間 | Yes |
| status | [Status.EditionStatus](#statuseditionstatus-schema) |  | Yes |

#### Status.EditionStatus Schema

composing は組んでいる途中、published は組み終えた、no_candidates は候補の記事がまだない、not_configured は Claude のトークンが未設定、failed は決めた回数だけ失敗した

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Status.EditionStatus | string, <br>**Available values:** "composing", "published", "no_candidates", "not_configured", "failed" | composing は組んでいる途中、published は組み終えた、no_candidates は候補の記事がまだない、not_configured は Claude のトークンが未設定、failed は決めた回数だけ失敗した |  |

#### Status.LlmDailyUsage Schema

1日の LLM の利用量

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| date | date | 呼び出しを始めた日付。日本時間 | Yes |
| call_count | integer | すべての用途の、呼び出した回数の合計 | Yes |
| cost_usd | double | すべての用途の、見積もった金額の合計（米ドル） | Yes |
| purposes | [ [Status.LlmPurposeUsage](#statusllmpurposeusage-schema) ] | 用途ごとの内訳。金額の大きい順。呼び出しのなかった用途は含まない | Yes |

#### Status.LlmPurpose Schema

edition は紙面、article_digest は記事の要点、topic_deep_dive は話題の深掘り、edition_recomposition は紙面の手動の組み直し、recomposed_topic_deep_dive は組み直した紙面の話題の深掘り、article_translation は記事の日本語訳、article_detailed_digest は記事の詳しい要点、article_field_discovery は新しいタグを探す呼び出し。話題の深掘りの2つは、いまは呼び出さない

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| Status.LlmPurpose | string, <br>**Available values:** "edition", "article_digest", "topic_deep_dive", "edition_recomposition", "recomposed_topic_deep_dive", "article_translation", "article_detailed_digest", "article_field_discovery" | edition は紙面、article_digest は記事の要点、topic_deep_dive は話題の深掘り、edition_recomposition は紙面の手動の組み直し、recomposed_topic_deep_dive は組み直した紙面の話題の深掘り、article_translation は記事の日本語訳、article_detailed_digest は記事の詳しい要点、article_field_discovery は新しいタグを探す呼び出し。話題の深掘りの2つは、いまは呼び出さない |  |

#### Status.LlmPurposeUsage Schema

1日の LLM の呼び出しのうち、1つの用途の分

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| purpose | [Status.LlmPurpose](#statusllmpurpose-schema) |  | Yes |
| call_count | integer | 呼び出した回数。失敗した呼び出しと、終わっていない呼び出しも含む | Yes |
| cost_usd | double | Claude Code が見積もった金額の合計（米ドル）。請求される額ではない。応答のなかった呼び出しの分は含まない | Yes |

#### Status.Status Schema

稼働状況

| Name | Type | Description | Required |
| ---- | ---- | ----------- | -------- |
| database | [Status.DatabaseState](#statusdatabasestate-schema) |  | Yes |
| worker_last_processed_at | dateTime or null | worker が最後に定期タスクを処理した時刻。まだ処理していないときと、DB に接続できないときは null | Yes |
| latest_edition | [Status.EditionState](#statuseditionstate-schema) or null | 組み終えていないものも含めて、最も新しい紙面。まだないときと、DB に接続できないときは null | Yes |
| llm_usage | [ [Status.LlmDailyUsage](#statusllmdailyusage-schema) ] or null | 今日を含む直近7日の LLM の利用量。今日から日付の新しい順で、呼び出しのなかった日も含む。DB に接続できないときは null | Yes |
