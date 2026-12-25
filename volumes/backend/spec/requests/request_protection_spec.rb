# ミドルウェアが実際のアプリに組み込まれていることを確かめる。拒否の条件の網羅は
# spec/lib/cross_site_request_guard_spec.rb で行う。
RSpec.describe "他サイトからの要求への守り", type: :request do
  it "決めた名前以外の Host を拒否する" do
    get "/api/status", headers: { "Host" => "attacker.example" }

    expect(response).to have_http_status(:forbidden)
  end

  it "他サイトからの変更の要求を拒否する" do
    post "/api/status", headers: { "Sec-Fetch-Site" => "cross-site", "Origin" => "https://attacker.example" }

    expect(response).to have_http_status(:forbidden)
  end

  it "同じオリジンからの変更の要求はルーティングまで届く" do
    post "/api/status", headers: { "Sec-Fetch-Site" => "same-origin", "Origin" => "http://www.example.com" }

    expect(response).to have_http_status(:not_found)
  end

  it "他サイトのオリジンに CORS を許可しない" do
    get "/api/status", headers: { "Origin" => "https://attacker.example" }

    expect(response.headers.keys.grep(/\Aaccess-control-/i)).to be_empty
  end
end
