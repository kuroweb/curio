import "@typespec/http";
import "@typespec/openapi";
import "./common.tsp";

using Http;
using OpenAPI;

namespace Curio.Feedback;

@doc("opened は元のページを開いた、read は開かずに既読にした、unread は未読に戻した")
enum ReactionKind {
  opened,
  read,
  unread,
}

@doc("記録した反応")
@extension("additionalProperties", false)
model Reaction {
  @doc("反応の ID。記録するたびに新しくなる")
  id: int64;

  @doc("反応を付けた記事の ID")
  article_id: int64;

  kind: ReactionKind;

  @doc("反応を記録した日時")
  created_at: offsetDateTime;
}

@doc("記録する反応")
@extension("additionalProperties", false)
model CreateReactionRequest {
  @doc("反応を付ける記事の ID")
  article_id: int64;

  kind: ReactionKind;
}

@tag("Feedback")
@route("/api/v1/feedback/reactions")
interface ReactionOperations {
  @doc("記事への反応を1件足す。前の反応は上書きしない。opened と read で既読に、unread で未読になる")
  @returnsDoc("足した反応")
  @post
  create(@body body: CreateReactionRequest):
    | {
        @statusCode _: 201;
        @body body: Reaction;
      }
    | Common.BadRequest<"kind がないか、使えない値">
    | Common.NotFound<"記事がない">;
}
