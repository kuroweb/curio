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

@extension("additionalProperties", false)
model Reaction {
  id: int64;
  article_id: int64;
  kind: ReactionKind;
  created_at: offsetDateTime;
}

@extension("additionalProperties", false)
model CreateReactionRequest {
  article_id: int64;
  kind: ReactionKind;
}

@tag("Feedback")
@route("/api/v1/feedback/reactions")
interface ReactionOperations {
  @doc("記録を1件足す。opened と read で既読に、unread で未読になる")
  @post
  create(@body body: CreateReactionRequest):
    | {
        @statusCode _: 201;
        @body body: Reaction;
      }
    | Common.BadRequest
    | Common.NotFound;
}
