import "@typespec/http";
import "@typespec/openapi";
import "./status.tsp";

using Http;
using OpenAPI;

@service(#{ title: "curio API" })
@info(#{ version: "0.1.0" })
namespace Curio;
