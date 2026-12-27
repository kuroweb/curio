import "@typespec/http";
import "@typespec/openapi";

using Http;
using OpenAPI;

namespace Curio.Common;

@doc("エラーの内容")
@extension("additionalProperties", false)
model ErrorDetail {
  @doc("HTTP ステータスと同じ値")
  code: int32;

  @doc("利用者に見せる日本語の文言")
  message: string;

  @doc("いつも空")
  details: unknown[];
}

@doc("失敗したときの応答")
@extension("additionalProperties", false)
model Error {
  error: ErrorDetail;
}

@doc(Reason)
model BadRequest<Reason extends valueof string> {
  @statusCode _: 400;
  @body body: Error;
}

@doc(Reason)
model NotFound<Reason extends valueof string> {
  @statusCode _: 404;
  @body body: Error;
}

@doc(Reason)
model Conflict<Reason extends valueof string> {
  @statusCode _: 409;
  @body body: Error;
}
