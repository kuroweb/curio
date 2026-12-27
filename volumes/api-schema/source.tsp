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

@doc("前後の空白を除いて保存する")
@minLength(1)
@maxLength(100)
scalar SourceName extends string;

@doc("取得方法。rss は RSS と Atom、hacker_news は Hacker News の投稿の検索")
enum FetchMethod {
  rss,
  hacker_news,
}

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

@extension("additionalProperties", false)
model Source {
  id: int64;
  name: string;
  fetch_method: FetchMethod;

  @doc("取得する URL。hacker_news では、検索の条件から作る")
  url: string;

  @doc("null は、rss か、検索語で絞らない hacker_news")
  search_query: SearchQuery | null;

  @doc("rss では使わず、title を返す")
  search_attribute: SearchAttribute;

  @doc("null は rss")
  min_points: MinPoints | null;

  @doc("取得間隔（分）。null は投稿頻度から自動で決める")
  fetch_interval_minutes: int32 | null;

  @doc("false は休止中")
  enabled: boolean;

  @doc("取得した応答で足りないときに、記事のページも読んで冒頭の文章と画像を補うか")
  read_article_pages: boolean;

  @doc("登録済みの取得が終わっていないか")
  fetching: boolean;

  @doc("次に取得する予定の時刻。休止中は、再開したときにこの時刻から予定に戻る")
  next_fetch_at: offsetDateTime;

  @doc("いまの URL で最後に成功した時刻。変更がなかった取得も含む。null は成功したことがない")
  last_succeeded_at: offsetDateTime | null;

  @doc("最後に読み取れた件数。null は、いまの URL で読み取れたことがない")
  item_count: int32 | null;

  @doc("最後に読み取れた取得での新着の件数。変更がなければ 0")
  new_item_count: int32 | null;

  @doc("最後に読み取れた取得が全件新着で、取りこぼした疑いがあるか")
  all_items_new: boolean;

  @doc("連続で失敗した回数。プロキシの失敗は数えない")
  failure_count: int32;

  @doc("最後の取得が失敗した理由。null は失敗していない")
  last_error: string | null;
}

@extension("additionalProperties", false)
model SourceList {
  @doc("登録した順")
  sources: Source[];
}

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
  fetch_method?: FetchMethod = FetchMethod.rss;

  @doc("rss では必須。hacker_news では指定できない")
  url?: FeedUrl;

  @doc("rss では指定できない。null は、検索語で絞らず、ポイントの下限を満たすすべての投稿")
  search_query?: SearchQuery | null = null;

  @doc("rss では指定できない。hacker_news で省略すると title")
  search_attribute?: SearchAttribute;

  @doc("hacker_news では必須。rss では指定できない")
  min_points?: MinPoints;
};

@extension("additionalProperties", false)
model CreateSourceRequest {
  name: SourceName;
  ...FetchTarget;

  @doc("取得間隔（分）。null は投稿頻度から自動で決める")
  @minValue(30)
  @maxValue(1440)
  fetch_interval_minutes?: int32 | null = null;

  enabled?: boolean = true;

  @doc("取得した応答で足りないときに、記事のページも読んで冒頭の文章と画像を補うか。省略すると、rss は true、hacker_news は false")
  read_article_pages?: boolean;
}

@doc("省略した項目は変えない。取得方法は変えられない。url、search_query、search_attribute、min_points を変えると、取得の状況を消してすぐに取得する")
@extension("additionalProperties", false)
model UpdateSourceRequest {
  name?: SourceName;

  @doc("hacker_news では指定できない")
  url?: FeedUrl;

  @doc("rss では指定できない。null は、検索語で絞らず、ポイントの下限を満たすすべての投稿")
  search_query?: SearchQuery | null;

  @doc("rss では指定できない")
  search_attribute?: SearchAttribute;

  @doc("rss では指定できない")
  min_points?: MinPoints;

  @doc("取得間隔（分）。null は投稿頻度から自動で決める")
  @minValue(30)
  @maxValue(1440)
  fetch_interval_minutes?: int32 | null;

  enabled?: boolean;

  @doc("取得した応答で足りないときに、記事のページも読んで冒頭の文章と画像を補うか")
  read_article_pages?: boolean;
}

@doc("登録前の試し取得。情報源と記事は保存しない")
@extension("additionalProperties", false)
model TrialFetch {
  id: int64;

  @doc("取得する URL。hacker_news では、検索の条件から作る")
  url: string;

  @doc("null は終わっていない")
  finished_at: offsetDateTime | null;

  @doc("読み取れた件数。null は終わっていないか、失敗した")
  item_count: int32 | null;

  @doc("読み取れた記事の題名。先頭の20件まで")
  titles: string[];

  @doc("失敗した理由。null は失敗していない")
  error: string | null;
}

@extension("additionalProperties", false)
model CreateTrialFetchRequest {
  ...FetchTarget;
}

@tag("Source")
@route("/api/v1/source/sources")
interface SourceOperations {
  @get
  index(): SourceList;

  @get
  show(@path id: int64): Source | Common.NotFound;

  @doc("409 は同じ URL か、同じ検索の条件が登録済みのとき")
  @post
  create(@body body: CreateSourceRequest):
    | {
        @statusCode _: 201;
        @body body: Source;
      }
    | Common.BadRequest
    | Common.Conflict;

  @doc("409 は同じ URL か、同じ検索の条件が登録済みのとき")
  @patch(#{ implicitOptionality: false })
  update(@path id: int64, @body body: UpdateSourceRequest):
    | Source
    | Common.BadRequest
    | Common.NotFound
    | Common.Conflict;

  @doc("この情報源だけから集めた記事も、その反応と一緒に消す。「あとで読む」に取っておいた記事も含む")
  @delete
  delete(@path id: int64):
    | {
        @statusCode _: 204;
      }
    | Common.NotFound;

  @doc("消したときの影響を調べる。何も消さない")
  @route("{id}/deletion_preview")
  @get
  deletion_preview(@path id: int64): DeletionPreview | Common.NotFound;

  @doc("次の予定を待たずに取得する。取得を待っている間は何もしない。400 は休止中のとき")
  @route("{id}/fetch")
  @post
  fetch(@path id: int64):
    | {
        @statusCode _: 202;
        @body body: Source;
      }
    | Common.BadRequest
    | Common.NotFound;
}

@tag("Source")
@route("/api/v1/source/trial_fetches")
interface TrialFetchOperations {
  @doc("取得は非同期に行う。結果は返した id で読む")
  @post
  create(@body body: CreateTrialFetchRequest):
    | {
        @statusCode _: 202;
        @body body: TrialFetch;
      }
    | Common.BadRequest;

  @doc("作ってから1日で消える")
  @get
  show(@path id: int64): TrialFetch | Common.NotFound;
}
