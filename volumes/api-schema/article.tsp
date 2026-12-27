import "@typespec/http";
import "@typespec/openapi";
import "./common.tsp";

using Http;
using OpenAPI;

namespace Curio.Article;

@extension("additionalProperties", false)
model ArticleSource {
  id: int64;
  name: string;
}

@extension("additionalProperties", false)
model ArticleDigest {
  @doc("日本語に訳した題名。null は、元の題名が日本語か、訳さずに残す題名")
  title: string | null;

  @doc("何が書いてあるかを、LLM が日本語の短い文章にまとめたもの。null は、材料が足りずに書けない")
  summary: string | null;
}

@doc("release はリリース、incident は障害・脆弱性、news はニュース、guide は解説、experience は体験談、opinion は意見、research は研究・調査、tool はツール・作品")
enum ArticleKind {
  release,
  incident,
  news,
  guide,
  experience,
  opinion,
  research,
  tool,
}

@extension("additionalProperties", false)
model Field {
  id: int64;
  name: string;
}

@extension("additionalProperties", false)
model FieldList {
  @doc("公開から30日以内の記事に付いた分野。名前の順")
  fields: Field[];
}

@extension("additionalProperties", false)
model Article {
  id: int64;

  @doc("元の題名")
  title: string;

  @doc("元のページの URL。null は URL のない記事")
  url: string | null;

  @doc("冒頭の文章。タグを除いたテキストで、200文字を超える分は切って「…」を付ける。null は取れていない")
  excerpt: string | null;

  @doc("LLM が書いた要点と、訳した題名。null は、まだ書いていないか、どちらもない")
  digest: ArticleDigest | null;

  @doc("LLM が選んだ記事の種類。null は、まだ選んでいないか、どれにも当たらない")
  kind: ArticleKind | null;

  @doc("LLM が付けた、何についての記事かを表す分野。最も当てはまる順に2つまで。空は、まだ付けていないか、決められない")
  fields: Field[];

  @doc("サムネイルのパス。null は画像がない")
  thumbnail_url: string | null;

  @doc("相手サイトが示した公開日時。間違っていることもある。null は不明")
  published_at: offsetDateTime | null;

  @doc("新着順の並びに使う日時。公開日時が不明か、curio が初めて見た日時より後なら、初めて見た日時")
  posted_at: offsetDateTime;

  read: boolean;

  @doc("「あとで読む」に取っておいているか。既読とは関係しない")
  saved: boolean;

  @doc("この記事を載せた情報源。先に載せた順")
  sources: ArticleSource[];
}

@extension("additionalProperties", false)
model ArticleList {
  @doc("posted_at の新しい順。50件まで")
  articles: Article[];

  @doc("続きを読むときに cursor に渡す値。null は続きがない")
  next_cursor: string | null;
}

@extension("additionalProperties", false)
model SavedArticleList {
  @doc("取っておいた日時の新しい順。50件まで")
  articles: Article[];

  @doc("続きを読むときに cursor に渡す値。null は続きがない")
  next_cursor: string | null;
}

@doc("front は一面、main は主な話題、brief はその他の話題")
enum EditionSection {
  front,
  main,
  brief,
}

@extension("additionalProperties", false)
model EditionTopic {
  id: int64;
  section: EditionSection;

  @doc("LLM が書いた見出し")
  headline: string;

  @doc("LLM が書いた要約。null はその他の話題")
  summary: string | null;

  @doc("LLM が書いた、重要と見た理由。null はその他の話題")
  reason: string | null;

  @doc("深掘りを読めるか。その他の話題はいつも false")
  has_deep_dive: boolean;

  @doc("話題にまとめた記事。先頭が代表の記事で、1件以上ある")
  articles: Article[];
}

@extension("additionalProperties", false)
model DeepDiveParagraph {
  @doc("LLM が書いた文章")
  text: string;

  @doc("もとになった記事の id。topic の articles にあるものだけを、その順で返す。空は、もとになった記事がすべて消えた")
  article_ids: int64[];
}

@extension("additionalProperties", false)
model ArticleDifference {
  @doc("topic の articles にある記事の id")
  article_id: int64;

  @doc("LLM が書いた、ほかの記事との違い")
  text: string;
}

@extension("additionalProperties", false)
model DeepDive {
  topic: EditionTopic;

  @doc("何が起きたか。1段落以上ある")
  what_happened: DeepDiveParagraph[];

  @doc("何が変わるか。空は、記事に書かれていない")
  what_changes: DeepDiveParagraph[];

  @doc("誰に関係するか。空は、記事に書かれていない")
  who_is_affected: DeepDiveParagraph[];

  @doc("記事ごとの違い。topic の articles の順。空は、比べる記事がないか、違いがない")
  differences: ArticleDifference[];
}

@extension("additionalProperties", false)
model Edition {
  @doc("紙面の日付。日本時間")
  issued_on: plainDate;

  @doc("1つ前の紙面の日付。紙面のない日は飛ばす。null は前の紙面がない")
  previous_issued_on: plainDate | null;

  @doc("1つ後の紙面の日付。紙面のない日は飛ばす。null は後の紙面がない")
  next_issued_on: plainDate | null;

  @doc("載せた話題。一面（ない日もある）、主な話題、その他の話題の順で、その中では重要な順")
  topics: EditionTopic[];
}

@extension("additionalProperties", false)
model LatestEdition {
  @doc("組み終えた紙面のうち、最も新しいもの。null は、組み終えた紙面がまだない")
  edition: Edition | null;
}

@extension("additionalProperties", false)
model EditionTopicSummary {
  id: int64;
  section: EditionSection;

  @doc("LLM が書いた見出し")
  headline: string;
}

@extension("additionalProperties", false)
model EditionSummary {
  @doc("紙面の日付。日本時間")
  issued_on: plainDate;

  @doc("先頭の話題から5件まで。紙面の順。空は話題がない")
  topics: EditionTopicSummary[];

  @doc("先頭の話題の代表の記事。null は話題がない")
  lead_article: Article | null;
}

@extension("additionalProperties", false)
model EditionList {
  @doc("組み終えた紙面。issued_on の新しい順。50件まで")
  editions: EditionSummary[];

  @doc("続きを読むときに cursor に渡す値。null は続きがない")
  next_cursor: string | null;
}

@doc("手動で組むときの、紙面の候補")
@extension("additionalProperties", false)
model EditionCandidateList {
  @doc("LLM に渡す記事。posted_at の新しい順。60件まで")
  articles: Article[];

  @doc("候補が多すぎて、LLM に渡さない記事の件数")
  omitted_count: int32;
}

@doc("queued は順番待ち、running は組んでいる途中、succeeded は組み終えた、failed は組めなかった")
enum EditionRecompositionStatus {
  queued,
  running,
  succeeded,
  failed,
}

@doc("紙面の手動の組み直し")
@extension("additionalProperties", false)
model EditionRecomposition {
  id: int64;

  @doc("組む紙面の日付。日本時間")
  issued_on: plainDate;

  status: EditionRecompositionStatus;

  @doc("組めなかった理由。null は失敗していない")
  error: string | null;

  @doc("組み直しを受け付けた日時")
  created_at: offsetDateTime;
}

@doc("組み直しの状況と、今日の残りの回数")
@extension("additionalProperties", false)
model EditionRecompositionList {
  @doc("新しい順。10件まで")
  recompositions: EditionRecomposition[];

  @doc("日本時間の今日、あと何回 LLM を呼べるか")
  remaining_count: int32;
}

@doc("組み直しの始め方")
@extension("additionalProperties", false)
model CreateEditionRecompositionRequest {
  @doc("組む紙面の日付。日本時間の今日まで。今日は朝6時を過ぎてから指定できる")
  issued_on: plainDate;
}

@tag("Article")
@route("/api/v1/article/articles")
interface ArticleOperations {
  @get
  index(
    @doc("この情報源に載った記事に絞る")
    @query
    source_id?: int64,

    @doc("この種類の記事に絞る")
    @query
    kind?: ArticleKind,

    @doc("この分野が付いた記事に絞る")
    @query
    field_id?: int64,

    @doc("true は未読に絞る")
    @query
    unread?: boolean = false,

    @doc("空白で区切った言葉を、題名、冒頭の文章、本文、要点のどれかに、すべて含む記事に絞る。言葉ごとに、含む場所は違ってよい。英字の大文字と小文字、英数字とカタカナの全角と半角は区別しない。英数字は、単語の先頭からの一致だけを数える。空白だけなら絞り込まない")
    @maxLength(100)
    @query
    query?: string,

    @doc("前の応答の next_cursor。省略すると先頭から返す")
    @query
    cursor?: string,
  ): ArticleList | Common.BadRequest;
}

@tag("Article")
@route("/api/v1/article/fields")
interface FieldOperations {
  @get
  index(): FieldList;
}

@tag("Article")
@route("/api/v1/article/articles/{article_id}/thumbnail")
interface ThumbnailOperations {
  @doc("幅352、高さ198ピクセルの画像。404 は、thumbnail_url が null の記事のとき")
  @get
  show(@path article_id: int64):
    | {
        @header contentType: "image/webp";
        @body body: bytes;
      }
    | Common.NotFound;
}

@tag("Article")
@route("/api/v1/article/saved_articles")
interface SavedArticleOperations {
  @get
  index(
    @doc("前の応答の next_cursor。省略すると先頭から返す")
    @query
    cursor?: string,
  ): SavedArticleList | Common.BadRequest;

  @doc("取っておく。取っておいた記事なら何も変えず、並びも変わらない")
  @put
  update(@path article_id: int64):
    | {
        @statusCode _: 204;
      }
    | Common.NotFound;

  @doc("外す。取っておいていない記事なら何も変えない")
  @delete
  delete(@path article_id: int64):
    | {
        @statusCode _: 204;
      }
    | Common.NotFound;
}

@tag("Article")
@route("/api/v1/article/editions")
interface EditionOperations {
  @get
  index(
    @doc("前の応答の next_cursor。省略すると先頭から返す")
    @query
    cursor?: string,
  ): EditionList | Common.BadRequest;

  @route("/latest")
  @get
  latest(): LatestEdition;

  @doc("404 は、組み終えた紙面がない日付のとき")
  @get
  show(@path issued_on: plainDate): Edition | Common.NotFound;
}

@tag("Article")
@route("/api/v1/article/editions/{issued_on}/topics/{topic_id}/deep_dive")
interface DeepDiveOperations {
  @doc("404 は、その日の紙面に話題がないか、深掘りがないとき")
  @get
  show(@path issued_on: plainDate, @path topic_id: int64):
    | DeepDive
    | Common.NotFound;
}

@doc("組めない日付のとき")
model UnavailableIssueDate {
  ...Common.BadRequest;
}

@doc("組めない日付か、同じ日付を組んでいる途中か、1日の回数を使い切ったとき")
model UnavailableRecomposition {
  ...Common.BadRequest;
}

@doc("同じ日付の要求が重なったとき")
model ConflictedRecomposition {
  ...Common.Conflict;
}

@tag("Article")
@route("/api/v1/article/editions/{issued_on}/candidates")
interface EditionCandidateOperations {
  @summary("紙面の候補の一覧")
  @doc("この日付の紙面を手動で組むときの候補を返す。LLM は呼ばない")
  @returnsDoc("候補の記事")
  @get
  index(
    @doc("紙面の日付。日本時間の今日まで。今日は朝6時を過ぎてから指定できる")
    @path
    issued_on: plainDate,
  ): EditionCandidateList | UnavailableIssueDate;
}

@tag("Article")
@route("/api/v1/article/edition_recompositions")
interface EditionRecompositionOperations {
  @summary("紙面の組み直しの状況")
  @doc("最近の組み直しと、今日の残りの回数を返す")
  @returnsDoc("組み直しの状況")
  @get
  index(): EditionRecompositionList;

  @summary("紙面の組み直し")
  @doc("紙面があれば置き換え、なければ作る。非同期に組み、組めなければ元の紙面を残す")
  @returnsDoc("受け付けた組み直し")
  @post
  create(@body body: CreateEditionRecompositionRequest):
    | {
        @statusCode _: 202;
        @body body: EditionRecomposition;
      }
    | UnavailableRecomposition
    | ConflictedRecomposition;
}
