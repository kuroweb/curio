# curio

## Tables

| Name | Columns | Comment | Type |
| ---- | ------- | ------- | ---- |
| [public.article_contents](public.article_contents.md) | 8 | 記事の本文 | BASE TABLE |
| [public.article_digests](public.article_digests.md) | 9 | 記事に何が書いてあるかを、LLM が日本語でまとめた要点 | BASE TABLE |
| [public.article_fields](public.article_fields.md) | 5 | 記事に付けたタグ | BASE TABLE |
| [public.article_images](public.article_images.md) | 10 | 本文の画像のうち、元のページに大きさが書かれていないものと、調べた大きさ | BASE TABLE |
| [public.article_previews](public.article_previews.md) | 12 | 記事の冒頭の文章と、サムネイルを取るための状況 | BASE TABLE |
| [public.article_reading_aids](public.article_reading_aids.md) | 10 | 記事を読む助けとして、頼まれてから LLM が書いた日本語訳か詳しい要点 | BASE TABLE |
| [public.article_search_texts](public.article_search_texts.md) | 5 | 記事を言葉で探すためのテキスト | BASE TABLE |
| [public.article_social_counts](public.article_social_counts.md) | 9 | 記事に相手のサービスで付いた、いいねやブックマークの数。種類ごとに1行 | BASE TABLE |
| [public.article_tab_fields](public.article_tab_fields.md) | 4 | タブに選んだタグ | BASE TABLE |
| [public.article_tab_sources](public.article_tab_sources.md) | 4 | タブに選んだ情報源 | BASE TABLE |
| [public.article_tabs](public.article_tabs.md) | 5 | 名前を付けた記事の集まり。選んだタグか情報源の、どれかに当たる記事が入る | BASE TABLE |
| [public.article_thumbnails](public.article_thumbnails.md) | 5 | 記事のサムネイル | BASE TABLE |
| [public.articles](public.articles.md) | 10 | 同じ URL の掲載を1つに束ねた記事 | BASE TABLE |
| [public.edition_articles](public.edition_articles.md) | 7 | 紙面の候補にした記事 | BASE TABLE |
| [public.edition_field_settings](public.edition_field_settings.md) | 4 | 紙面の重要度を判断するときに重視するタグの、画面での指定。1行だけを持つ | BASE TABLE |
| [public.edition_recompositions](public.edition_recompositions.md) | 7 | 紙面の手動の組み直しの1回ごとの記録 | BASE TABLE |
| [public.edition_topics](public.edition_topics.md) | 8 | 紙面に載せた話題 | BASE TABLE |
| [public.editions](public.editions.md) | 5 | 「今日」の1日分の紙面 | BASE TABLE |
| [public.entries](public.entries.md) | 10 | 情報源への記事の掲載。同じ記事が複数の情報源に載ることがある | BASE TABLE |
| [public.excluded_sites](public.excluded_sites.md) | 4 | 記事を取り込まないサイト | BASE TABLE |
| [public.fetch_histories](public.fetch_histories.md) | 9 | 取得の1回ごとの結果 | BASE TABLE |
| [public.fetch_results](public.fetch_results.md) | 9 | 取得した応答。同じ情報源の同じ本文は1行にまとめる | BASE TABLE |
| [public.fields](public.fields.md) | 7 | 記事が何についてのものかを表すタグ | BASE TABLE |
| [public.llm_calls](public.llm_calls.md) | 12 | LLM の呼び出しの1回ごとの記録 | BASE TABLE |
| [public.reactions](public.reactions.md) | 4 | 記事への反応の1回ごとの記録。上書きせずに追記する | BASE TABLE |
| [public.sites](public.sites.md) | 7 | 接続の間隔を守る相手サイト。同じホストの情報源が共有する | BASE TABLE |
| [public.sources](public.sources.md) | 26 | 記事を集める情報源 | BASE TABLE |
| [public.trial_fetches](public.trial_fetches.md) | 10 | 情報源を登録する前の試し取得 | BASE TABLE |
| [public.worker_heartbeats](public.worker_heartbeats.md) | 2 | worker の稼働の記録。全ワーカーで1行だけを持つ | BASE TABLE |

## Stored procedures and functions

| Name | ReturnType | Arguments | Type |
| ---- | ------- | ------- | ---- |
| public.set_limit | float4 | real | FUNCTION |
| public.show_limit | float4 |  | FUNCTION |
| public.show_trgm | _text | text | FUNCTION |
| public.similarity | float4 | text, text | FUNCTION |
| public.similarity_op | bool | text, text | FUNCTION |
| public.word_similarity | float4 | text, text | FUNCTION |
| public.word_similarity_op | bool | text, text | FUNCTION |
| public.word_similarity_commutator_op | bool | text, text | FUNCTION |
| public.similarity_dist | float4 | text, text | FUNCTION |
| public.word_similarity_dist_op | float4 | text, text | FUNCTION |
| public.word_similarity_dist_commutator_op | float4 | text, text | FUNCTION |
| public.gtrgm_in | gtrgm | cstring | FUNCTION |
| public.gtrgm_out | cstring | gtrgm | FUNCTION |
| public.gtrgm_consistent | bool | internal, text, smallint, oid, internal | FUNCTION |
| public.gtrgm_distance | float8 | internal, text, smallint, oid, internal | FUNCTION |
| public.gtrgm_compress | internal | internal | FUNCTION |
| public.gtrgm_decompress | internal | internal | FUNCTION |
| public.gtrgm_penalty | internal | internal, internal, internal | FUNCTION |
| public.gtrgm_picksplit | internal | internal, internal | FUNCTION |
| public.gtrgm_union | gtrgm | internal, internal | FUNCTION |
| public.gtrgm_same | internal | gtrgm, gtrgm, internal | FUNCTION |
| public.gin_extract_value_trgm | internal | text, internal | FUNCTION |
| public.gin_extract_query_trgm | internal | text, internal, smallint, internal, internal, internal, internal | FUNCTION |
| public.gin_trgm_consistent | bool | internal, smallint, text, integer, internal, internal, internal, internal | FUNCTION |
| public.gin_trgm_triconsistent | char | internal, smallint, text, integer, internal, internal, internal | FUNCTION |
| public.strict_word_similarity | float4 | text, text | FUNCTION |
| public.strict_word_similarity_op | bool | text, text | FUNCTION |
| public.strict_word_similarity_commutator_op | bool | text, text | FUNCTION |
| public.strict_word_similarity_dist_op | float4 | text, text | FUNCTION |
| public.strict_word_similarity_dist_commutator_op | float4 | text, text | FUNCTION |
| public.gtrgm_options | void | internal | FUNCTION |

## Relations

```mermaid
erDiagram

"public.article_contents" }o--|| "public.articles" : ""
"public.article_digests" }o--|| "public.articles" : ""
"public.article_fields" }o--|| "public.articles" : ""
"public.article_fields" }o--|| "public.fields" : ""
"public.article_images" }o--|| "public.articles" : ""
"public.article_previews" }o--|| "public.articles" : ""
"public.article_reading_aids" }o--|| "public.articles" : ""
"public.article_search_texts" }o--|| "public.articles" : ""
"public.article_social_counts" }o--|| "public.articles" : ""
"public.article_tab_fields" }o--|| "public.article_tabs" : ""
"public.article_tab_fields" }o--|| "public.fields" : ""
"public.article_tab_sources" }o--|| "public.article_tabs" : ""
"public.article_tab_sources" }o--|| "public.sources" : ""
"public.article_thumbnails" }o--|| "public.articles" : ""
"public.edition_articles" }o--|| "public.articles" : ""
"public.edition_articles" }o--o| "public.edition_topics" : ""
"public.edition_articles" }o--|| "public.editions" : ""
"public.edition_topics" }o--|| "public.editions" : ""
"public.entries" }o--|| "public.articles" : ""
"public.entries" }o--|| "public.sources" : ""
"public.fetch_histories" }o--|| "public.sources" : ""
"public.fetch_results" }o--|| "public.sources" : ""
"public.llm_calls" }o--o| "public.editions" : ""
"public.reactions" }o--|| "public.articles" : ""

"public.article_contents" {
  bigint article_id FK
}
"public.article_digests" {
  bigint article_id FK
}
"public.article_fields" {
  bigint article_id FK
  bigint field_id FK
}
"public.article_images" {
  bigint article_id FK
}
"public.article_previews" {
  bigint article_id FK
}
"public.article_reading_aids" {
  bigint article_id FK
}
"public.article_search_texts" {
  bigint article_id FK
}
"public.article_social_counts" {
  bigint article_id FK
}
"public.article_tab_fields" {
  bigint article_tab_id FK
  bigint field_id FK
}
"public.article_tab_sources" {
  bigint article_tab_id FK
  bigint source_id FK
}
"public.article_tabs" {
  bigint id
}
"public.article_thumbnails" {
  bigint article_id FK
}
"public.articles" {
  bigint id
}
"public.edition_articles" {
  bigint edition_id FK
  bigint article_id FK
  bigint edition_topic_id FK
}
"public.edition_field_settings" {
}
"public.edition_recompositions" {
}
"public.edition_topics" {
  bigint id
  bigint edition_id FK
}
"public.editions" {
  bigint id
}
"public.entries" {
  bigint source_id FK
  bigint article_id FK
}
"public.excluded_sites" {
}
"public.fetch_histories" {
  bigint source_id FK
}
"public.fetch_results" {
  bigint source_id FK
}
"public.fields" {
  bigint id
}
"public.llm_calls" {
  bigint edition_id FK
}
"public.reactions" {
  bigint article_id FK
}
"public.sites" {
}
"public.sources" {
  bigint id
}
"public.trial_fetches" {
}
"public.worker_heartbeats" {
}
```

---

> Generated by [tbls](https://github.com/k1LoW/tbls)
