import "@typespec/http";
import "@typespec/openapi";
import "./common.tsp";

using Http;
using OpenAPI;

namespace Curio.Article;

@doc("記事を載せた情報源")
@extension("additionalProperties", false)
model ArticleSource {
  @doc("情報源の ID。記事の一覧の source_id に渡せる")
  id: int64;

  @doc("利用者が付けた名前")
  name: string;
}

@doc("LLM が書いた要点と、日本語に訳した題名")
@extension("additionalProperties", false)
model ArticleDigest {
  @doc("日本語に訳した題名。null は、元の題名が日本語か、訳さずに残す題名")
  title: string | null;

  @doc("何が書いてあるかを、LLM が日本語の短い文章にまとめたもの。null は、材料が足りずに書けない")
  summary: string | null;
}

@doc("記事が何についてのものかを表すタグ")
@extension("additionalProperties", false)
model Field {
  @doc("タグの ID。記事の一覧の field_id に渡せる")
  id: int64;

  @doc("LLM が最初に書いたとおりの名前か、利用者が付けた名前")
  name: string;
}

@doc("zenn_like は Zenn のいいね、qiita_like は Qiita のいいね、hatena_bookmark は、はてなブックマークの数、hacker_news_point は Hacker News のポイント")
enum ArticleSocialCountKind {
  zenn_like,
  qiita_like,
  hatena_bookmark,
  hacker_news_point,
}

@doc("記事に相手のサービスで付いた、いいねやブックマークの数")
@extension("additionalProperties", false)
model ArticleSocialCount {
  @doc("どのサービスの、何の数か")
  kind: ArticleSocialCountKind;

  @doc("最後に受け取った数。見つけてから7日を過ぎた記事などでは、いまの数と違うことがある")
  count: int32;
}

@doc("記事の絞り込みに使うタグ")
@extension("additionalProperties", false)
model FieldList {
  @doc("公開から30日以内の記事に付いたか、足してから30日以内のタグ。除外したタグは入らない。名前の順")
  fields: Field[];
}

@doc("利用者が管理するタグ")
@extension("additionalProperties", false)
model ManagedField {
  ...Field;

  @doc("LLM が選び、絞り込みの選択肢に出るタグか")
  active: boolean;

  @doc("利用者が除外したタグか。true なら、active はいつも false")
  excluded: boolean;

  @doc("付いている記事の数。公開から30日を過ぎた記事も数える")
  article_count: int32;
}

@doc("利用者が管理するタグの一覧")
@extension("additionalProperties", false)
model ManagedFieldList {
  @doc("すべてのタグ。名前の順")
  fields: ManagedField[];
}

@doc("タグの追加")
@extension("additionalProperties", false)
model CreateFieldRequest {
  @doc("タグの名前。前後の空白を除き、続く空白を1つにして、20文字まで")
  name: string;
}

@doc("タグの変更。渡した項目だけを変える")
@extension("additionalProperties", false)
model UpdateFieldRequest {
  @doc("新しい名前。前後の空白を除き、続く空白を1つにして、20文字まで")
  name?: string;

  @doc("true なら除外し、false なら戻す")
  excluded?: boolean;
}

@doc("「すべての記事」のタブに出すタグ。先頭の「すべて」のタブは含まない")
@extension("additionalProperties", false)
model FieldTabSetting {
  @doc("タブに出す順。最近の記事に付いていないタグも入る。空は指定していない")
  fields: Field[];
}

@doc("タブに出すタグの変更")
@extension("additionalProperties", false)
model UpdateFieldTabSettingRequest {
  @doc("タブに出すタグの ID を、出す順にすべて並べたもの。同じ ID は2つ入れられない。空の配列なら、指定をやめる")
  field_ids: int64[];
}

@doc("名前を付けた記事の集まり。選んだタグか情報源の、どれかに当たる記事が入る")
@extension("additionalProperties", false)
model Tab {
  @doc("タブの ID。記事の一覧の tab_id に渡せる。名前、順番、中身を変えても変わらない")
  id: int64;

  @doc("利用者が付けた名前。ほかのタブと同じこともある")
  name: string;

  @doc("選んだタグ。名前の順。除外したタグは入らない")
  fields: Field[];

  @doc("選んだ情報源。登録した順")
  sources: ArticleSource[];
}

@doc("利用者が作ったタブの一覧")
@extension("additionalProperties", false)
model TabList {
  @doc("すべてのタブ。利用者が並べた順。先頭に出す「すべて」は含まない")
  tabs: Tab[];
}

@doc("保存するタブ")
@extension("additionalProperties", false)
model TabInput {
  @doc("いまあるタブの ID。null なら新しく作る")
  id: int64 | null;

  @doc("タブの名前。前後の空白を除き、続く空白を1つにして、20文字まで")
  name: string;

  @doc("選ぶタグの ID。同じ ID は2つ入れられない。空なら、タグでは記事を入れない")
  field_ids: int64[];

  @doc("選ぶ情報源の ID。同じ ID は2つ入れられない。空なら、情報源では記事を入れない")
  source_ids: int64[];
}

@doc("タブの変更")
@extension("additionalProperties", false)
model UpdateTabsRequest {
  @doc("残すタブと新しいタブを、出す順にすべて並べたもの。同じ ID は2つ入れられない")
  tabs: TabInput[];
}

@doc("同じ URL の掲載を1つに束ねた記事")
@extension("additionalProperties", false)
model Article {
  @doc("記事の ID。記事1件、既読、「あとで読む」、サムネイルの API に渡す")
  id: int64;

  @doc("元の題名。最後に取得したときのもの")
  title: string;

  @doc("元のページの URL。null は URL のない記事")
  url: string | null;

  @doc("冒頭の文章。タグを除いたテキストで、200文字を超える分は切って「…」を付ける。null は取れていない")
  excerpt: string | null;

  @doc("LLM が書いた要点と、訳した題名。null は、まだ書いていないか、どちらもない")
  digest: ArticleDigest | null;

  @doc("LLM が付けた、何についての記事かを表すタグ。最も当てはまる順に2つまで。空は、まだ付けていないか、決められない")
  fields: Field[];

  @doc("サムネイルのパス。null は画像がない")
  thumbnail_url: string | null;

  @doc("相手サイトが示した公開日時。間違っていることもある。null は不明")
  published_at: offsetDateTime | null;

  @doc("新着順の並びに使う日時。公開日時が不明か、curio が初めて見た日時より後なら、初めて見た日時")
  posted_at: offsetDateTime;

  @doc("最後の反応が opened か read か。反応がなければ false")
  read: boolean;

  @doc("「あとで読む」に取っておいているか。既読とは関係しない")
  saved: boolean;

  @doc("この記事を載せた情報源。先に載せた順")
  sources: ArticleSource[];

  @doc("種類ごとに1つまでの、いいねやブックマークの数。enum の値の順。空は、まだ受け取っていないか、数のない記事")
  social_counts: ArticleSocialCount[];
}

@doc("本文つきの記事")
@extension("additionalProperties", false)
model ArticleDetail {
  ...Article;

  @doc("記事を読む画面に出す本文。取得した応答の本文と記事のページの本文のうち、文字が多いほう。許可したタグと属性だけで組み立てた HTML で、リンクと画像の URL は http か https だけ。タグを除いて20,000文字まで。null は、本文を取れていないか、短くて要約と見分けられないか、HTML を残す前に取得した")
  body: string | null;

  @doc("本文が長く、20,000文字で切ったか")
  body_truncated: boolean;
}

@doc("条件に合う記事")
@extension("additionalProperties", false)
model FoundArticle {
  ...Article;

  @doc("query の言葉のうち、題名、訳した題名、要点（要点がなければ冒頭の文章）のどれにもない最初の1つの前後を、取得した応答にあった本文から抜き出した100文字までのテキスト。本文になければ、冒頭の文章から抜き出す。続きがある側に「…」を付ける。null は、query がないか、すべての言葉が題名か要点か冒頭の文章にある")
  match_excerpt: string | null;
}

@doc("条件に合う記事の、1回分")
@extension("additionalProperties", false)
model ArticleList {
  @doc("posted_at の新しい順。50件まで")
  articles: FoundArticle[];

  @doc("続きを読むときに cursor に渡す値。null は続きがない")
  next_cursor: string | null;
}

@doc("「あとで読む」に取っておいた記事の、1回分")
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

@doc("紙面に載せた話題。同じ出来事や連載の記事を1つにまとめる")
@extension("additionalProperties", false)
model EditionTopic {
  @doc("話題の ID。紙面を組み直すと変わる")
  id: int64;

  section: EditionSection;

  @doc("LLM が書いた見出し")
  headline: string;

  @doc("LLM が書いた要約。null はその他の話題")
  summary: string | null;

  @doc("LLM が書いた、重要と見た理由。null はその他の話題")
  reason: string | null;

  @doc("話題にまとめた記事。先頭が代表の記事で、1件以上ある")
  articles: Article[];
}

@doc("1日分の紙面。LLM が候補の重要度を判断し、話題に分けて組む")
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

@doc("最新の紙面")
@extension("additionalProperties", false)
model LatestEdition {
  @doc("組み終えた紙面のうち、最も新しいもの。null は、組み終えた紙面がまだない")
  edition: Edition | null;
}

@doc("話題のうち、見出しまでの項目")
@extension("additionalProperties", false)
model EditionTopicSummary {
  @doc("話題の ID。紙面を組み直すと変わる")
  id: int64;

  section: EditionSection;

  @doc("LLM が書いた見出し")
  headline: string;
}

@doc("紙面のうち、日付と先頭の話題")
@extension("additionalProperties", false)
model EditionSummary {
  @doc("紙面の日付。日本時間")
  issued_on: plainDate;

  @doc("先頭の話題から5件まで。紙面の順。空は話題がない")
  topics: EditionTopicSummary[];

  @doc("先頭の話題の代表の記事。null は話題がない")
  lead_article: Article | null;
}

@doc("組み終えた紙面の、1回分")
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

@doc("日付を指定した、紙面の手動の組み直し")
@extension("additionalProperties", false)
model EditionRecomposition {
  @doc("組み直しの ID。受け付けた順に増える")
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

@doc("紙面の重要度を判断するときに重視するタグ。names が空なら、LLM が候補の記事から読み取る")
@extension("additionalProperties", false)
model EditionFieldSetting {
  @doc("画面で指定したタグの名前。足した順。記事に付けるタグとは別に持ち、記事のタグが一覧から外れても残る。空は指定していない")
  names: string[];
}

@doc("重視するタグの変更")
@extension("additionalProperties", false)
model UpdateEditionFieldSettingRequest {
  @doc("画面で指定するタグの名前をすべて並べたもの。1つ20文字まで、全部で10個まで。すでに指定してある名前だけなら、超えていても残せる。前後の空白を除き、続く空白と改行は1つの空白にし、空の名前は除く。全角と半角、大文字と小文字、空白だけが違う名前は、先のものだけを残す。空の配列なら、画面での指定をやめる")
  names: string[];
}

@doc("queued は順番待ち、running は書いている途中、succeeded は書き終えた、failed は書けなかった")
enum ArticleReadingAidStatus {
  queued,
  running,
  succeeded,
  failed,
}

@doc("日本語訳と詳しい要点に共通の状況")
model ArticleReadingAid {
  @doc("頼めるか。false は、本文が条件に合わない")
  available: boolean;

  @doc("null は、頼んでいないか、頼んだあとに本文が変わった")
  status: ArticleReadingAidStatus | null;

  @doc("書けなかった理由。null は失敗していない")
  error: string | null;
}

@doc("LLM が日本語に訳した記事の本文と、その状況。available の false は、本文がないか、日本語の記事")
@extension("additionalProperties", false)
model ArticleTranslation {
  ...ArticleReadingAid;

  @doc("訳した本文。タグの並びは原文と同じ。null は書き終えていない")
  body: string | null;
}

@doc("本文に出てくる言葉の補足")
@extension("additionalProperties", false)
model ArticleTerm {
  @doc("本文にある表記のままの言葉")
  term: string;

  @doc("言葉の短い説明")
  description: string;
}

@doc("LLM が本文から書いた詳しい要点と、その状況。available の false は、本文がないか短い")
@extension("additionalProperties", false)
model ArticleDetailedDigest {
  ...ArticleReadingAid;

  @doc("何が書いてあるか。3〜5個。空は書き終えていない")
  points: string[];

  @doc("何が新しいか。null は、書き終えていないか、記事に書かれていない")
  novelty: string | null;

  @doc("前提になる言葉の補足。3個まで。空は、書き終えていないか、補足する言葉がない")
  terms: ArticleTerm[];
}

@tag("Article")
@route("/api/v1/article/articles")
interface ArticleOperations {
  @doc("集めた記事を新着順に返す。条件を組み合わせると、すべてに当てはまる記事に絞る")
  @returnsDoc("条件に合う記事")
  @get
  index(
    @doc("この情報源に載った記事に絞る")
    @query
    source_id?: int64,

    @doc("このタグが付いた記事に絞る")
    @query
    field_id?: int64,

    @doc("このタブに入る記事に絞る。ないタブなら0件")
    @query
    tab_id?: int64,

    @doc("true は未読に絞る")
    @query
    unread?: boolean = false,

    @doc("空白で区切った言葉を、題名、冒頭の文章、取得した応答にあった本文、要点と訳した題名のどれかに、すべて含む記事に絞る。言葉ごとに、含む場所は違ってよい。英字の大文字と小文字、英数字とカタカナの全角と半角は区別しない。英数字は、単語の先頭からの一致だけを数える。空白だけなら絞り込まない")
    @maxLength(100)
    @query
    query?: string,

    @doc("前の応答の next_cursor。省略すると先頭から返す")
    @query
    cursor?: string,
  ):
    | ArticleList
    | Common.BadRequest<"query が100文字を超えるか、ほかの条件か cursor の値が正しくない">;

  @doc("記事1件を、本文つきで返す。既読にはしない")
  @returnsDoc("本文つきの記事")
  @get
  show(
    @doc("読む記事の ID")
    @path
    id: int64,
  ): ArticleDetail | Common.NotFound<"記事がない">;
}

@tag("Article")
@route("/api/v1/article/fields")
interface FieldOperations {
  @doc("記事の絞り込みに使うタグをすべて返す")
  @returnsDoc("絞り込みに使うタグ")
  @get
  index(): FieldList;
}

@tag("Article")
@route("/api/v1/article/managed_fields")
interface ManagedFieldOperations {
  @doc("絞り込みに出ないタグと、除外したタグも含めて、すべてのタグを返す")
  @returnsDoc("すべてのタグ")
  @get
  index(): ManagedFieldList;

  @doc("タグを足す。記事がまだなくても、足してから30日は LLM が選ぶ")
  @returnsDoc("足したタグ")
  @post
  create(@body body: CreateFieldRequest):
    | {
        @statusCode _: 201;
        @body field: Field;
      }
    | Common.BadRequest<"名前がないか、長すぎるか、使えない文字がある">
    | Common.Conflict<"同じ名前のタグがある。全角と半角、大文字と小文字、空白の違いは同じとみなす。除外したタグも含む">;

  @doc("タグの名前を変えるか、除外するか、戻す。付いている記事との対応は変えない。除外したタグは、記事と絞り込みに出さず、LLM が書いても付けない。タブからも外し、戻してもタブには戻さない")
  @returnsDoc("変えたあとのタグ")
  @patch(#{ implicitOptionality: false })
  update(
    @doc("変えるタグの ID")
    @path
    id: int64,

    @body body: UpdateFieldRequest,
  ):
    | Field
    | Common.BadRequest<"名前がないか、長すぎるか、使えない文字がある">
    | Common.NotFound<"タグがない">
    | Common.Conflict<"同じ名前のタグがほかにある。全角と半角、大文字と小文字、空白の違いは同じとみなす。除外したタグも含む">;
}

@tag("Article")
@route("/api/v1/article/field_tab_setting")
interface FieldTabSettingOperations {
  @doc("タブに出すタグを返す")
  @returnsDoc("タブに出すタグ")
  @get
  show(): FieldTabSetting;

  @doc("タブに出すタグと順番を、まとめて変える。渡さなかったタグはタブから外す")
  @returnsDoc("変えたあとのタブに出すタグ")
  @put
  update(@body body: UpdateFieldTabSettingRequest):
    | FieldTabSetting
    | Common.BadRequest<"field_ids がないか、同じ ID が2つあるか、除外したタグか、ないタグが入っている">;
}

@tag("Article")
@route("/api/v1/article/tabs")
interface TabOperations {
  @doc("利用者が作ったタブを返す")
  @returnsDoc("すべてのタブ")
  @get
  show(): TabList;

  @doc("タブの名前、順番、中身を、まとめて変える。渡さなかったタグと情報源はタブから外し、渡さなかったタブは消す")
  @returnsDoc("変えたあとのすべてのタブ")
  @put
  update(@body body: UpdateTabsRequest):
    | TabList
    | Common.BadRequest<"tabs がないか、名前がないか、長すぎるか、使えない文字があるか、同じ ID が2つあるか、除外したタグか、ないタブ、タグ、情報源が入っている">;
}

@tag("Article")
@route("/api/v1/article/articles/{article_id}/thumbnail")
interface ThumbnailOperations {
  @doc("記事のサムネイルを返す。ブラウザに1日キャッシュさせる")
  @returnsDoc("幅352、高さ198ピクセルの WebP の画像")
  @get
  show(
    @doc("サムネイルを読む記事の ID")
    @path
    article_id: int64,
  ):
    | {
        @header contentType: "image/webp";
        @body body: bytes;
      }
    | Common.NotFound<"記事がないか、記事の thumbnail_url が null">;
}

@tag("Article")
@route("/api/v1/article/saved_articles")
interface SavedArticleOperations {
  @doc("「あとで読む」に取っておいた記事を、取っておいた日時の新しい順に返す")
  @returnsDoc("取っておいた記事")
  @get
  index(
    @doc("前の応答の next_cursor。省略すると先頭から返す")
    @query
    cursor?: string,
  ): SavedArticleList | Common.BadRequest<"cursor の値が正しくない">;

  @doc("記事を「あとで読む」に取っておく。取っておいた記事なら何も変えず、並びも変わらない")
  @returnsDoc("取っておいた")
  @put
  update(
    @doc("取っておく記事の ID")
    @path
    article_id: int64,
  ):
    | {
        @statusCode _: 204;
      }
    | Common.NotFound<"記事がない">;

  @doc("記事を「あとで読む」から外す。取っておいていない記事なら何も変えない")
  @returnsDoc("外した")
  @delete
  delete(
    @doc("外す記事の ID")
    @path
    article_id: int64,
  ):
    | {
        @statusCode _: 204;
      }
    | Common.NotFound<"記事がない">;
}

@tag("Article")
@route("/api/v1/article/editions")
interface EditionOperations {
  @doc("組み終えた紙面を、日付の新しい順に返す")
  @returnsDoc("組み終えた紙面")
  @get
  index(
    @doc("前の応答の next_cursor。省略すると先頭から返す")
    @query
    cursor?: string,
  ): EditionList | Common.BadRequest<"cursor の値が正しくない">;

  @doc("組み終えた紙面のうち、最も新しいものを返す。今日の紙面がまだなければ、それより前の日のもの")
  @returnsDoc("最新の紙面")
  @route("/latest")
  @get
  latest(): LatestEdition;

  @doc("指定した日付の紙面を返す")
  @returnsDoc("その日の紙面")
  @get
  show(
    @doc("紙面の日付。日本時間")
    @path
    issued_on: plainDate,
  ): Edition | Common.NotFound<"その日に組み終えた紙面がない">;
}

@tag("Article")
@route("/api/v1/article/editions/{issued_on}/candidates")
interface EditionCandidateOperations {
  @doc("この日付の紙面を手動で組むときの候補を返す。LLM は呼ばない")
  @returnsDoc("候補の記事")
  @get
  index(
    @doc("紙面の日付。日本時間の今日まで。今日は朝6時を過ぎてから指定できる")
    @path
    issued_on: plainDate,
  ): EditionCandidateList | Common.BadRequest<"組めない日付">;
}

@tag("Article")
@route("/api/v1/article/articles/{article_id}/translation")
interface ArticleTranslationOperations {
  @doc("記事の日本語訳と、その状況を返す")
  @returnsDoc("日本語訳と、その状況")
  @get
  show(
    @doc("読む記事の ID")
    @path
    article_id: int64,
  ): ArticleTranslation | Common.NotFound<"記事がない">;

  @doc("記事の日本語訳を頼む。非同期に訳す。訳し終えているか、訳している途中なら、新しく始めずにその状況を返す")
  @returnsDoc("受け付けた日本語訳の状況")
  @post
  create(
    @doc("訳す記事の ID")
    @path
    article_id: int64,
  ):
    | {
        @statusCode _: 202;
        @body body: ArticleTranslation;
      }
    | Common.BadRequest<"本文がないか、日本語の記事か、1日の回数を使い切った">
    | Common.NotFound<"記事がない">;
}

@tag("Article")
@route("/api/v1/article/articles/{article_id}/detailed_digest")
interface ArticleDetailedDigestOperations {
  @doc("記事の詳しい要点と、その状況を返す")
  @returnsDoc("詳しい要点と、その状況")
  @get
  show(
    @doc("読む記事の ID")
    @path
    article_id: int64,
  ): ArticleDetailedDigest | Common.NotFound<"記事がない">;

  @doc("記事の詳しい要点を頼む。非同期に書く。書き終えているか、書いている途中なら、新しく始めずにその状況を返す")
  @returnsDoc("受け付けた詳しい要点の状況")
  @post
  create(
    @doc("まとめる記事の ID")
    @path
    article_id: int64,
  ):
    | {
        @statusCode _: 202;
        @body body: ArticleDetailedDigest;
      }
    | Common.BadRequest<"本文がないか短いか、1日の回数を使い切った">
    | Common.NotFound<"記事がない">;
}

@tag("Article")
@route("/api/v1/article/edition_recompositions")
interface EditionRecompositionOperations {
  @doc("最近の組み直しと、今日の残りの回数を返す")
  @returnsDoc("組み直しの状況")
  @get
  index(): EditionRecompositionList;

  @doc("紙面があれば置き換え、なければ作る。非同期に組み、組めなければ元の紙面を残す")
  @returnsDoc("受け付けた組み直し")
  @post
  create(@body body: CreateEditionRecompositionRequest):
    | {
        @statusCode _: 202;
        @body body: EditionRecomposition;
      }
    | Common.BadRequest<"組めない日付か、同じ日付を組んでいる途中か、1日の回数を使い切った">
    | Common.Conflict<"同じ日付の要求が重なった">;
}

@tag("Article")
@route("/api/v1/article/edition_field_setting")
interface EditionFieldSettingOperations {
  @doc("紙面の重要度を判断するときに重視するタグを返す")
  @returnsDoc("重視するタグ")
  @get
  show(): EditionFieldSetting;

  @doc("重視するタグを画面での指定に変える。次に紙面を組むときから使い、組み終えた紙面は変えない")
  @returnsDoc("変えたあとの重視するタグ")
  @put
  update(@body body: UpdateEditionFieldSettingRequest):
    | EditionFieldSetting
    | Common.BadRequest<"names がないか、足した名前が長すぎるか、多すぎる">;
}
