import "@typespec/http";
import "@typespec/openapi";

using Http;
using OpenAPI;

namespace Curio.Status;

@doc("DB に接続できるか")
enum DatabaseState {
  ok,
  unavailable,
}

@doc("稼働状況")
@extension("additionalProperties", false)
model Status {
  database: DatabaseState;

  @doc("worker が最後に定期タスクを処理した時刻。まだ処理していないときと、DB に接続できないときは null")
  worker_last_processed_at: offsetDateTime | null;
}

@route("/api/status")
interface StatusOperations {
  @doc("稼働状況を返す。DB に接続できないときも、同じ形の本文を 503 で返す")
  @get
  show():
    | {
        @statusCode _: 200;
        @body body: Status;
      }
    | {
        @statusCode _: 503;
        @body body: Status;
      };
}
