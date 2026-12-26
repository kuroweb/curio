RSpec.describe CrossSiteRequestGuard do
  def status_for(method, headers)
    app = described_class.new(->(_env) { [200, {}, []] })
    env = { "HTTP_HOST" => "curio.example:8480" }.merge(headers)
    Rack::MockRequest.new(app).request(method, "/api/articles", env).status
  end

  allowed = {
    "Sec-Fetch-Site と Origin が同じオリジンを示す" =>
      { "HTTP_SEC_FETCH_SITE" => "same-origin", "HTTP_ORIGIN" => "http://curio.example:8480" },
    "Sec-Fetch-Site だけがあり、同じオリジンを示す" => { "HTTP_SEC_FETCH_SITE" => "same-origin" },
    "HTTP で Sec-Fetch-Site がなく、Origin が一致する" => { "HTTP_ORIGIN" => "http://curio.example:8480" },
    "TLS を終端するプロキシの後ろで、Origin が一致する" =>
      { "HTTP_HOST" => "curio.example", "HTTP_X_FORWARDED_PROTO" => "https",
        "HTTP_ORIGIN" => "https://curio.example" }
  }
  rejected = {
    "他サイトからの要求" => { "HTTP_SEC_FETCH_SITE" => "cross-site", "HTTP_ORIGIN" => "https://attacker.example" },
    "同じドメインの別のホスト" => { "HTTP_SEC_FETCH_SITE" => "same-site", "HTTP_ORIGIN" => "http://other.example:8480" },
    "Sec-Fetch-Site が same-origin でも Origin が違う" =>
      { "HTTP_SEC_FETCH_SITE" => "same-origin", "HTTP_ORIGIN" => "https://attacker.example" },
    "Origin が一致しても Sec-Fetch-Site が cross-site" =>
      { "HTTP_SEC_FETCH_SITE" => "cross-site", "HTTP_ORIGIN" => "http://curio.example:8480" },
    "Sec-Fetch-Site がなく、ポートだけ違う" => { "HTTP_ORIGIN" => "http://curio.example:9999" },
    "Origin が null" => { "HTTP_ORIGIN" => "null" },
    "両方のヘッダーがない" => {}
  }

  %w[POST PUT PATCH DELETE].each do |method|
    allowed.each do |name, headers|
      it("#{method}: #{name}なら通すこと") { expect(status_for(method, headers)).to eq(200) }
    end

    rejected.each do |name, headers|
      it("#{method}: #{name}なら拒否すること") { expect(status_for(method, headers)).to eq(403) }
    end
  end

  %w[GET HEAD].each do |method|
    it "#{method}: 状態を変えないので、他サイトからでも通すこと" do
      expect(status_for(method, { "HTTP_SEC_FETCH_SITE" => "cross-site" })).to eq(200)
    end
  end
end
