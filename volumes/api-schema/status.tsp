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

@extension("additionalProperties", false)
model Status {
  database: DatabaseState;

  @doc("worker が最後に定期タスクを処理した時刻。まだ処理していないときと、DB に接続できないときは null")
  worker_last_processed_at: offsetDateTime | null;
}

@tag("Status")
@route("/api/v1/status")
interface StatusOperations {
  @doc("503 は DB に接続できないとき")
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
