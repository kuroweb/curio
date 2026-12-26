# 拒否の条件は cross_site_request_guard_spec.rb で網羅するので、ここではアプリに組み込まれていることだけを見る。
RSpec.describe "他サイトからの要求への守り", type: :request do
  it "決めた名前以外の Host を拒否すること" do
    get "/api/v1/status", headers: { "Host" => "attacker.example" }

    expect(response).to have_http_status(:forbidden)
  end

  it "他サイトからの変更の要求を拒否すること" do
    post "/api/v1/status", headers: { "Sec-Fetch-Site" => "cross-site", "Origin" => "https://attacker.example" }

    expect(response).to have_http_status(:forbidden)
  end

  it "同じオリジンからの変更の要求はルーティングまで届くこと" do
    post "/api/v1/status", headers: { "Sec-Fetch-Site" => "same-origin", "Origin" => "http://www.example.com" }

    expect(response).to have_http_status(:not_found)
  end

  it "他サイトのオリジンに CORS を許可しないこと" do
    get "/api/v1/status", headers: { "Origin" => "https://attacker.example" }

    expect(response.headers.keys.grep(/\Aaccess-control-/i)).to be_empty
  end

  context "HTTPS を終端したプロキシから転送されたとき" do
    def post_from(origin, headers = {})
      post "/api/v1/status", headers: { "X-Forwarded-Proto" => "https", "Origin" => origin }.merge(headers)
    end

    it "https の同じオリジンからの変更の要求はルーティングまで届くこと" do
      post_from("https://www.example.com", "Sec-Fetch-Site" => "same-origin")

      expect(response).to have_http_status(:not_found)
    end

    it "別のオリジンからの変更の要求を拒否すること" do
      ["https://attacker.example", "http://www.example.com"].each do |origin|
        post_from(origin)

        expect(response).to have_http_status(:forbidden)
        expect(response.parsed_body).to eq("error" => "cross_site_request")
      end
    end

    it "許可していない Host を、Origin が一致していても拒否すること" do
      post_from("https://attacker.example", "Host" => "attacker.example")

      expect(response).to have_http_status(:forbidden)
      expect(response.body).not_to include("cross_site_request")
    end
  end
end
