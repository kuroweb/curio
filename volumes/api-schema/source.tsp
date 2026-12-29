import "@typespec/http";
import "@typespec/openapi";
import "./common.tsp";

using Http;
using OpenAPI;

namespace Curio.Source;

@doc("http か https の URL。ユーザー名とパスワードは含められない。フラグメントは除いて保存する")
@minLength(1)
@maxLength(2000)
scalar FeedUrl extends string;

@doc("利用者が付ける名前。前後の空白を除いて保存する")
@minLength(1)
@maxLength(100)
scalar SourceName extends string;

@doc("取得方法。rss は RSS と Atom、html は記事の一覧の Web ページ、hacker_news は Hacker News の投稿の検索")
enum FetchMethod {
  rss,
  html,
  hacker_news,
}

@doc("a 要素に当てはまる CSS セレクター。前後の空白を除いて保存する")
@minLength(1)
@maxLength(200)
scalar LinkSelector extends string;

@doc("投稿を探す検索語。前後の空白を除いて保存する。空白で区切るとすべての語、\"\" で囲むと語の並び、語の前に - を付けると除外")
@minLength(1)
@maxLength(200)
scalar SearchQuery extends string;

@doc("検索語を探す場所。title は投稿の題名、url は投稿のリンク先の URL。検索語がなければ使わない")
enum SearchAttribute {
  title,
  url,
}

@doc("投稿のポイントの下限")
@minValue(1)
@maxValue(10000)
scalar MinPoints extends int32;

@doc("情報源の設定と、いまの取得の状況")
@extension("additionalProperties", false)
model Source {
  @doc("情報源の ID。登録した順に増える")
  id: int64;

  @doc("利用者が付けた名前")
  name: string;

  fetch_method: FetchMethod;

  @doc("取得する URL。html では記事の一覧のページ。hacker_news では、検索の条件から作る")
  url: string;

  @doc("一覧のページにある、記事へのリンクのセレクター。null は html でない")
  link_selector: LinkSelector | null;

  @doc("投稿を探す検索語。null は、hacker_news でないか、検索語で絞らない")
  search_query: SearchQuery | null;

  @doc("検索語を探す場所。hacker_news でなければ使わず、title を返す")
  search_attribute: SearchAttribute;

  @doc("投稿のポイントの下限。null は hacker_news でない")
  min_points: MinPoints | null;

  @doc("取得間隔（分）。null は投稿頻度から自動で決める")
  fetch_interval_minutes: int32 | null;

  @doc("false は休止中")
  enabled: boolean;

  @doc("取得した応答で足りないときに、記事のページも読んで冒頭の文章、画像、本文を補うか")
  read_article_pages: boolean;

  @doc("話題になってから記事が載る、トレンドの情報源か。true では、公開から24時間を過ぎた記事も、この情報源で見つけてから24時間以内なら紙面の候補にする。最初の取得で見つけた記事は除く")
  trending: boolean;

  @doc("取得を待っているか、取得しているか")
  fetching: boolean;

  @doc("次に取得する予定の時刻。休止中は、再開したときにこの時刻から予定に戻る")
  next_fetch_at: offsetDateTime;

  @doc("いまの URL で最後に成功した時刻。変更がなかった取得も含む。null は成功したことがない")
  last_succeeded_at: offsetDateTime | null;

  @doc("最後に読み取れた件数。null は、いまの URL で読み取れたことがない")
  item_count: int32 | null;

  @doc("最後に読み取れた取得での新着の件数。変更がなければ 0。null は、いまの URL で読み取れたことがない")
  new_item_count: int32 | null;

  @doc("最後に読み取れた取得が全件新着で、取りこぼした疑いがあるか")
  all_items_new: boolean;

  @doc("連続で失敗した回数。プロキシの失敗は数えない")
  failure_count: int32;

  @doc("最後の取得が失敗した理由。null は失敗していない")
  last_error: string | null;
}

@doc("登録したすべての情報源")
@extension("additionalProperties", false)
model SourceList {
  @doc("登録した順。休止中も含む")
  sources: Source[];
}

@doc("情報源を削除したときに、一緒に消える記事と残る記事の件数")
@extension("additionalProperties", false)
model DeletionPreview {
  @doc("一緒に消える記事の件数。この情報源だけから集めた記事")
  deleted_article_count: int32;

  @doc("一緒に消える記事のうち、「あとで読む」に取っておいた記事の件数")
  deleted_saved_article_count: int32;

  @doc("残る記事の件数。ほかの情報源にも載った記事")
  kept_article_count: int32;
}

alias FetchTarget = {
  @doc("取得方法。url、link_selector、search_query、search_attribute、min_points のどれを使うかが決まる")
  fetch_method?: FetchMethod = FetchMethod.rss;

  @doc("取得する URL。rss と html では必須。hacker_news では指定できない")
  url?: FeedUrl;

  @doc("一覧のページにある、記事へのリンクのセレクター。html では必須。ほかでは指定できない")
  link_selector?: LinkSelector;

  @doc("投稿を探す検索語。hacker_news でだけ指定できる。null は、検索語で絞らず、ポイントの下限を満たすすべての投稿")
  search_query?: SearchQuery | null = null;

  @doc("検索語を探す場所。hacker_news でだけ指定できる。hacker_news で省略すると title")
  search_attribute?: SearchAttribute;

  @doc("投稿のポイントの下限。hacker_news では必須。ほかでは指定できない")
  min_points?: MinPoints;
};

@doc("登録する情報源の設定")
@extension("additionalProperties", false)
model CreateSourceRequest {
  name: SourceName;
  ...FetchTarget;

  @doc("取得間隔（分）。null は投稿頻度から自動で決める")
  @minValue(30)
  @maxValue(1440)
  fetch_interval_minutes?: int32 | null = null;

  @doc("false は、休止中のまま登録する")
  enabled?: boolean = true;

  @doc("取得した応答で足りないときに、記事のページも読んで冒頭の文章、画像、本文を補うか")
  read_article_pages?: boolean = true;

  @doc("話題になってから記事が載る、トレンドの情報源か。true では、公開から24時間を過ぎた記事も、この情報源で見つけてから24時間以内なら紙面の候補にする。最初の取得で見つけた記事は除く")
  trending?: boolean = false;
}

@doc("省略した項目は変えない。取得方法は変えられない。url、link_selector、search_query、search_attribute、min_points を変えると、取得の状況を消し、有効なら1分以内に取得のジョブを入れる")
@extension("additionalProperties", false)
model UpdateSourceRequest {
  name?: SourceName;

  @doc("取得する URL。hacker_news では指定できない")
  url?: FeedUrl;

  @doc("一覧のページにある、記事へのリンクのセレクター。html でだけ指定できる")
  link_selector?: LinkSelector;

  @doc("投稿を探す検索語。hacker_news でだけ指定できる。null は、検索語で絞らず、ポイントの下限を満たすすべての投稿")
  search_query?: SearchQuery | null;

  @doc("検索語を探す場所。hacker_news でだけ指定できる")
  search_attribute?: SearchAttribute;

  @doc("投稿のポイントの下限。hacker_news でだけ指定できる")
  min_points?: MinPoints;

  @doc("取得間隔（分）。null は投稿頻度から自動で決める")
  @minValue(30)
  @maxValue(1440)
  fetch_interval_minutes?: int32 | null;

  @doc("false は休止する。true にすると、休止前の次回の予定に戻る")
  enabled?: boolean;

  @doc("取得した応答で足りないときに、記事のページも読んで冒頭の文章、画像、本文を補うか")
  read_article_pages?: boolean;

  @doc("話題になってから記事が載る、トレンドの情報源か。true では、公開から24時間を過ぎた記事も、この情報源で見つけてから24時間以内なら紙面の候補にする。最初の取得で見つけた記事は除く")
  trending?: boolean;
}

@doc("取り込む OPML ファイル")
@extension("additionalProperties", false)
model CreateOpmlImportRequest {
  @doc("OPML ファイルの中身。UTF-8 で500KBまで、フィードは300件まで。文書型宣言は含められない")
  @minLength(1)
  @maxLength(512000)
  opml: string;
}

@doc("OPML ファイルのフィードのうち、情報源に登録しなかったもの")
@extension("additionalProperties", false)
model SkippedFeed {
  @doc("ファイルに書かれた名前。text 属性の値で、なければ title 属性の値。どちらもなければ空")
  name: string;

  @doc("ファイルに書かれた URL。空のこともある")
  url: string;

  @doc("飛ばした理由。利用者に見せる日本語の文言")
  reason: string;
}

@doc("OPML ファイルを取り込んだ結果")
@extension("additionalProperties", false)
model OpmlImport {
  @doc("情報源に登録した件数")
  imported_count: int32;

  @doc("飛ばしたフィード。ファイルに書かれた順")
  skipped: SkippedFeed[];
}

@doc("登録前の試し取得。情報源と記事は保存しない")
@extension("additionalProperties", false)
model TrialFetch {
  @doc("試し取得の ID。結果を読むときに渡す")
  id: int64;

  @doc("取得する URL。hacker_news では、検索の条件から作る")
  url: string;

  @doc("取得が終わった日時。失敗したときも入る。null は終わっていない")
  finished_at: offsetDateTime | null;

  @doc("読み取れた件数。null は終わっていないか、失敗した")
  item_count: int32 | null;

  @doc("読み取れた記事の題名。先頭の20件まで")
  titles: string[];

  @doc("失敗した理由。null は失敗していない")
  error: string | null;
}

@doc("試しに取得する対象")
@extension("additionalProperties", false)
model CreateTrialFetchRequest {
  ...FetchTarget;
}

@doc("記事を取り込まないサイト")
@extension("additionalProperties", false)
model ExcludedSite {
  @doc("除外するサイトの ID")
  id: int64;

  @doc("ドメイン。サブドメインも含めて、記事の URL のホスト名に当てはめる")
  domain: string;
}

@doc("登録したすべての除外するサイト")
@extension("additionalProperties", false)
model ExcludedSiteList {
  @doc("ドメインの順")
  excluded_sites: ExcludedSite[];
}

@doc("除外するサイトを登録したときに消える記事の件数")
@extension("additionalProperties", false)
model ExcludedSiteDeletionPreview {
  @doc("登録するドメイン。渡した値から取り出したもの")
  domain: string;

  @doc("消える記事の件数。ほかの情報源にも載った記事も含む")
  deleted_article_count: int32;

  @doc("消える記事のうち、「あとで読む」に取っておいた記事の件数")
  deleted_saved_article_count: int32;
}

@doc("ドメインか URL。URL は、ホスト名だけを使う。小文字にし、先頭の「www.」と末尾の「.」を除いて保存する。X のポストの URL は x.com に揃えて保存しているので、twitter.com は x.com にする")
@minLength(1)
@maxLength(2000)
scalar SiteDomain extends string;

@doc("登録する除外するサイト")
@extension("additionalProperties", false)
model CreateExcludedSiteRequest {
  domain: SiteDomain;
}

@doc("記事のページを読めずにあきらめた記事があるサイト")
@extension("additionalProperties", false)
model UnreadableSite {
  @doc("記事の URL のホスト名。先頭の「www.」は除く")
  domain: string;

  @doc("記事のページを読めずにあきらめた記事の件数")
  article_count: int32;
}

@doc("記事のページを読めずにあきらめた記事がある、すべてのサイト")
@extension("additionalProperties", false)
model UnreadableSiteList {
  @doc("件数の多い順。同じ件数なら、ドメインの順。除外したサイトは含まない")
  unreadable_sites: UnreadableSite[];
}

@tag("Source")
@route("/api/v1/source/sources")
interface SourceOperations {
  @doc("情報源をすべて返す")
  @returnsDoc("登録した情報源")
  @get
  index(): SourceList;

  @doc("情報源の設定と、取得の状況を返す")
  @returnsDoc("指定した情報源")
  @get
  show(
    @doc("読む情報源の ID")
    @path
    id: int64,
  ): Source | Common.NotFound<"情報源がない">;

  @doc("情報源を登録し、有効なら1分以内に取得のジョブを入れる。URL の先が RSS か Atom かは確かめない")
  @returnsDoc("登録した情報源")
  @post
  create(@body body: CreateSourceRequest):
    | {
        @statusCode _: 201;
        @body body: Source;
      }
    | Common.BadRequest<"必須の項目がないか、値が正しくないか、取得方法に合わない項目がある">
    | Common.Conflict<"同じ URL か、同じ検索の条件が登録済み">;

  @doc("情報源の設定を変える。休止と再開にも使う")
  @returnsDoc("変えたあとの情報源")
  @patch(#{ implicitOptionality: false })
  update(
    @doc("変える情報源の ID")
    @path
    id: int64,

    @body body: UpdateSourceRequest,
  ):
    | Source
    | Common.BadRequest<"値が正しくないか、取得方法を変えようとしたか、取得方法に合わない項目がある">
    | Common.NotFound<"情報源がない">
    | Common.Conflict<"同じ URL か、同じ検索の条件が登録済み">;

  @doc("情報源を削除する。取り消せない。この情報源だけから集めた記事も、その反応と一緒に消す。「あとで読む」に取っておいた記事も含む")
  @returnsDoc("削除した")
  @delete
  delete(
    @doc("削除する情報源の ID")
    @path
    id: int64,
  ):
    | {
        @statusCode _: 204;
      }
    | Common.NotFound<"情報源がない">;

  @doc("削除すると一緒に消える記事と、残る記事の件数を返す。何も消さない")
  @returnsDoc("消える記事と残る記事の件数")
  @route("{id}/deletion_preview")
  @get
  deletion_preview(
    @doc("削除の影響を調べる情報源の ID")
    @path
    id: int64,
  ): DeletionPreview | Common.NotFound<"情報源がない">;

  @doc("次回の予定を待たずに取得を始める。取得を待っているか取得中なら、何もしない")
  @returnsDoc("取得を受け付けた情報源。取得の結果はまだ入っていない")
  @route("{id}/fetch")
  @post
  fetch(
    @doc("取得する情報源の ID")
    @path
    id: int64,
  ):
    | {
        @statusCode _: 202;
        @body body: Source;
      }
    | Common.BadRequest<"情報源が休止中">
    | Common.NotFound<"情報源がない">;
}

@tag("Source")
@route("/api/v1/source/opml_imports")
interface OpmlImportOperations {
  @doc("OPML ファイルに書かれた RSS と Atom のフィードを、情報源としてまとめて登録し、1分以内に取得のジョブを入れる。フォルダの入れ子は無視する。設定は、情報源の登録の既定値にする。登録済みの URL と値の正しくないフィードは飛ばし、残りを登録する")
  @returnsDoc("登録した件数と、飛ばしたフィード。1件も登録しなかったときも含む")
  @post
  create(@body body: CreateOpmlImportRequest):
    | OpmlImport
    | Common.BadRequest<"OPML として読めないか、フィードがないか、大きさか件数の上限を超えている。1件も登録しない">;
}

@tag("Source")
@route("/api/v1/source/trial_fetches")
interface TrialFetchOperations {
  @doc("URL か Hacker News の検索を試しに取得する。取得は非同期に行うので、結果は返した id で読む")
  @returnsDoc("受け付けた試し取得。まだ終わっていない")
  @post
  create(@body body: CreateTrialFetchRequest):
    | {
        @statusCode _: 202;
        @body body: TrialFetch;
      }
    | Common.BadRequest<"必須の項目がないか、値が正しくないか、取得方法に合わない項目がある">;

  @doc("試し取得の状況と結果を返す。作ってから1日で消える")
  @returnsDoc("試し取得の状況と結果")
  @get
  show(
    @doc("試し取得を始めたときに返した id")
    @path
    id: int64,
  ): TrialFetch | Common.NotFound<"試し取得がないか、1日を過ぎて消えた">;
}

@tag("Source")
@route("/api/v1/source/excluded_sites")
interface ExcludedSiteOperations {
  @doc("除外するサイトをすべて返す")
  @returnsDoc("登録した除外するサイト")
  @get
  index(): ExcludedSiteList;

  @doc("除外するサイトを登録し、すでにあるそのサイトの記事を、その反応と一緒に消す。消した記事は戻せない。「あとで読む」に取っておいた記事と、ほかの情報源にも載った記事も含む。登録したあとは、どの情報源に載っても取り込まない")
  @returnsDoc("登録した除外するサイト")
  @post
  create(@body body: CreateExcludedSiteRequest):
    | {
        @statusCode _: 201;
        @body body: ExcludedSite;
      }
    | Common.BadRequest<"ドメインの形が正しくない">
    | Common.Conflict<"同じドメインが登録済み">;

  @doc("サイトの除外を外す。次の取得から、また記事を取り込む。登録したときに消した記事は戻さない")
  @returnsDoc("外した")
  @delete
  delete(
    @doc("外す除外するサイトの ID")
    @path
    id: int64,
  ):
    | {
        @statusCode _: 204;
      }
    | Common.NotFound<"除外するサイトがない">;

  @doc("登録すると消える記事の件数を返す。何も登録せず、何も消さない")
  @returnsDoc("登録するドメインと、消える記事の件数")
  @route("deletion_preview")
  @get
  deletion_preview(
    @query
    domain: SiteDomain,
  ):
    | ExcludedSiteDeletionPreview
    | Common.BadRequest<"ドメインの形が正しくないか、すでに登録済み">;
}

@tag("Source")
@route("/api/v1/source/unreadable_sites")
interface UnreadableSiteOperations {
  @doc("記事のページを読めずにあきらめた記事があるサイトを返す")
  @returnsDoc("読めなかったサイトと、記事の件数")
  @get
  index(): UnreadableSiteList;
}
