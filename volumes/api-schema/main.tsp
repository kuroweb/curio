import "@typespec/http";
import "@typespec/openapi";
import "./article.tsp";
import "./feedback.tsp";
import "./source.tsp";
import "./status.tsp";

using Http;
using OpenAPI;

@service(#{ title: "curio API" })
@info(#{ version: "0.1.0" })
namespace Curio;
