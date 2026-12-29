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

@doc("edition は紙面、article_digest は記事の要点、topic_deep_dive は話題の深掘り、edition_recomposition は紙面の手動の組み直し、recomposed_topic_deep_dive は組み直した紙面の話題の深掘り、article_translation は記事の日本語訳、article_detailed_digest は記事の詳しい要点、article_field_discovery は新しい分野を探す呼び出し。話題の深掘りの2つは、いまは呼び出さない")
enum LlmPurpose {
  edition,
  article_digest,
  topic_deep_dive,
  edition_recomposition,
  recomposed_topic_deep_dive,
  article_translation,
  article_detailed_digest,
  article_field_discovery,
}

@doc("1日の LLM の呼び出しのうち、1つの用途の分")
@extension("additionalProperties", false)
model LlmPurposeUsage {
  purpose: LlmPurpose;

  @doc("呼び出した回数。失敗した呼び出しと、終わっていない呼び出しも含む")
  call_count: int32;

  @doc("Claude Code が見積もった金額の合計（米ドル）。請求される額ではない。応答のなかった呼び出しの分は含まない")
  cost_usd: float64;
}

@doc("1日の LLM の利用量")
@extension("additionalProperties", false)
model LlmDailyUsage {
  @doc("呼び出しを始めた日付。日本時間")
  date: plainDate;

  @doc("すべての用途の、呼び出した回数の合計")
  call_count: int32;

  @doc("すべての用途の、見積もった金額の合計（米ドル）")
  cost_usd: float64;

  @doc("用途ごとの内訳。金額の大きい順。呼び出しのなかった用途は含まない")
  purposes: LlmPurposeUsage[];
}

@doc("稼働状況")
@extension("additionalProperties", false)
model Status {
  database: DatabaseState;

  @doc("worker が最後に定期タスクを処理した時刻。まだ処理していないときと、DB に接続できないときは null")
  worker_last_processed_at: offsetDateTime | null;

  @doc("組み終えていないものも含めて、最も新しい紙面。まだないときと、DB に接続できないときは null")
  latest_edition: EditionState | null;

  @doc("今日を含む直近7日の LLM の利用量。今日から日付の新しい順で、呼び出しのなかった日も含む。DB に接続できないときは null")
  llm_usage: LlmDailyUsage[] | null;
}

@doc("DB に接続できない。database は unavailable で、ほかの項目は null")
model Unavailable {
  @statusCode _: 503;
  @body body: Status;
}

@tag("Status")
@route("/api/v1/status")
interface StatusOperations {
  @doc("DB に接続できるか、worker が動いているか、紙面を組めたか、LLM をどれだけ使ったかを返す")
  @returnsDoc("DB に接続できたときの稼働状況")
  @get
  show():
    | {
        @statusCode _: 200;
        @body body: Status;
      }
    | Unavailable;
}
