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
model Article {
  id: int64;
  title: string;

  @doc("元のページの URL。null は URL のない記事")
  url: string | null;

  @doc("冒頭の文章。タグを除いたテキストで、200文字を超える分は切って「…」を付ける。null は取れていない")
  excerpt: string | null;

  @doc("サムネイルのパス。null は、画像がないか、同じ情報源の複数の記事で使い回されている")
  thumbnail_url: string | null;

  @doc("相手サイトが示した公開日時。間違っていることもある。null は不明")
  published_at: offsetDateTime | null;

  @doc("新着順の並びに使う日時。公開日時が不明か、curio が初めて見た日時より後なら、初めて見た日時")
  posted_at: offsetDateTime;

  read: boolean;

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
model DailyPick {
  @doc("日本時間の今日の日付")
  date: plainDate;

  @doc("今日読む分として選んだ順。20件まで。読んだ記事も含む")
  articles: Article[];
}

@tag("Article")
@route("/api/v1/article/articles")
interface ArticleOperations {
  @get
  index(
    @doc("この情報源に載った記事に絞る")
    @query
    source_id?: int64,

    @doc("true は未読に絞る")
    @query
    unread?: boolean = false,

    @doc("前の応答の next_cursor。省略すると先頭から返す")
    @query
    cursor?: string,
  ): ArticleList | Common.BadRequest;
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
@route("/api/v1/article/daily_pick")
interface DailyPickOperations {
  @get
  show(): DailyPick;
}
