import "@typespec/http";
import "@typespec/openapi";

using Http;
using OpenAPI;

namespace Curio.Common;

@extension("additionalProperties", false)
model ErrorDetail {
  @doc("HTTP ステータスと同じ値")
  code: int32;

  message: string;
  details: unknown[];
}

@extension("additionalProperties", false)
model Error {
  error: ErrorDetail;
}

model BadRequest {
  @statusCode _: 400;
  @body body: Error;
}

model NotFound {
  @statusCode _: 404;
  @body body: Error;
}

model Conflict {
  @statusCode _: 409;
  @body body: Error;
}
