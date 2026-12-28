import "@typespec/http";
import "@typespec/openapi";
import "./article.tsp";
import "./feedback.tsp";
import "./source.tsp";
import "./status.tsp";

using Http;
using OpenAPI;

@doc("登録した情報源から集めた記事を、選別して読む API。日時は UTC で返す。変更の要求は、同じオリジンの画面からだけ受け付け、ほかには 403 を返す。403 の本文は Common.Error ではなく、error に文字列の cross_site_request だけを入れる。どのエンドポイントも、想定外のエラーでは 503 と Common.Error を返す")
@service(#{ title: "curio API" })
@info(#{ version: "0.1.0" })
@tagMetadata(#[
  #{
    name: "Article",
    description: "集めた記事、分野、紙面を読む。記事を「あとで読む」に取っておく",
  },
  #{
    name: "Feedback",
    description: "記事への反応を記録し、既読と未読を切り替える",
  },
  #{
    name: "Source",
    description: "情報源を登録、変更、削除し、取得する。登録や変更の前に、試し取得で確かめる。記事を取り込まないサイトを決める",
  },
  #{ name: "Status", description: "DB、worker、紙面が動いているかを確かめる" }
])
namespace Curio;
