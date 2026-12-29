import "@typespec/http";
import "@typespec/openapi";

using Http;
using OpenAPI;

namespace Curio.Status;

@doc("DB に接続できるか。ok は接続できる、unavailable は接続できない")
enum DatabaseState {
  ok,
  unavailable,
}

@doc("composing は組んでいる途中、published は組み終えた、no_candidates は候補の記事がまだない、not_configured は Claude のトークンが未設定、failed は決めた回数だけ失敗した")
enum EditionStatus {
  composing,
  published,
  no_candidates,
  not_configured,
  failed,
}

@doc("紙面を組む状況")
@extension("additionalProperties", false)
model EditionState {
  @doc("紙面の日付。日本時間")
  issued_on: plainDate;

  status: EditionStatus;
}

@doc("稼働状況")
@extension("additionalProperties", false)
model Status {
  database: DatabaseState;

  @doc("worker が最後に定期タスクを処理した時刻。まだ処理していないときと、DB に接続できないときは null")
  worker_last_processed_at: offsetDateTime | null;

  @doc("組み終えていないものも含めて、最も新しい紙面。まだないときと、DB に接続できないときは null")
  latest_edition: EditionState | null;
}

@doc("DB に接続できない。database は unavailable で、ほかの項目は null")
model Unavailable {
  @statusCode _: 503;
  @body body: Status;
}

@tag("Status")
@route("/api/v1/status")
interface StatusOperations {
  @doc("DB に接続できるか、worker が動いているか、紙面を組めたかを返す")
  @returnsDoc("DB に接続できたときの稼働状況")
  @get
  show():
    | {
        @statusCode _: 200;
        @body body: Status;
      }
    | Unavailable;
}
