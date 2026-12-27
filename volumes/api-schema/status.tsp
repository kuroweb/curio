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

@doc("composing は組んでいる途中、published は組み終えた、not_configured は Claude のトークンが未設定、failed は決めた回数だけ失敗した")
enum EditionStatus {
  composing,
  published,
  not_configured,
  failed,
}

@extension("additionalProperties", false)
model EditionState {
  @doc("紙面の日付。日本時間")
  issued_on: plainDate;

  status: EditionStatus;
}

@extension("additionalProperties", false)
model Status {
  database: DatabaseState;

  @doc("worker が最後に定期タスクを処理した時刻。まだ処理していないときと、DB に接続できないときは null")
  worker_last_processed_at: offsetDateTime | null;

  @doc("組み終えていないものも含めて、最も新しい紙面。まだないときと、DB に接続できないときは null")
  latest_edition: EditionState | null;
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
