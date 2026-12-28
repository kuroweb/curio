RSpec.describe "/api/v1/source/excluded_sites", type: :request do
  let(:headers) { { "Origin" => "http://www.example.com" } }
  let(:path) { "/api/v1/source/excluded_sites" }

  def create_site_article(url, **)
    create_article(Source.first || create_source, normalized_url: url, **)
  end

  it "GET は、ドメインの順に返すこと" do
    ExcludedSite.create!(domain: "b.example")
    ExcludedSite.create!(domain: "a.example")

    get path

    assert_schema_conform(200)
    expect(response.parsed_body["excluded_sites"].pluck("domain")).to eq(%w[a.example b.example])
  end

  it "POST は URL からドメインを登録してそのサイトの記事を消し、同じドメインには 409 を返すこと" do
    create_site_article("https://www.nytimes.com/1")

    post path, params: { domain: "https://www.nytimes.com/" }, headers:, as: :json

    assert_schema_conform(201)
    expect(response.parsed_body).to eq("id" => ExcludedSite.sole.id, "domain" => "nytimes.com")
    expect(Article.count).to eq(0)

    post path, params: { domain: "nytimes.com" }, headers:, as: :json

    assert_schema_conform(409)
  end

  it "POST は、ドメインの形が正しくなければ 400 を返すこと" do
    [{ domain: "com" }, { domain: { a: 1 } }, {}].each do |params|
      post path, params:, headers:, as: :json

      assert_response_schema_confirm(400)
    end
    expect(ExcludedSite.count).to eq(0)
  end

  it "DELETE は除外を外し、応答が変わらない情報源も読み直すようにし、なければ 404 を返すこと" do
    excluded_site = ExcludedSite.create!(domain: "nytimes.com")
    source = create_source(etag: "a", last_modified: "b", content_digest: "c")

    delete "#{path}/#{excluded_site.id}", headers: headers

    assert_schema_conform(204)
    expect(ExcludedSite.count).to eq(0)
    expect(source.reload).to have_attributes(etag: nil, last_modified: nil, content_digest: nil)

    delete "#{path}/#{excluded_site.id}", headers: headers

    assert_schema_conform(404)
  end

  describe "GET /deletion_preview" do
    it "登録するドメインと、消える記事の件数を返し、何も消さないこと" do
      create_site_article("https://www.nytimes.com/1", saved_at: Time.current)
      create_site_article("https://nytimes.com/2")
      create_site_article("https://example.com/3", saved_at: Time.current)

      get "#{path}/deletion_preview", params: { domain: "https://www.nytimes.com/" }

      assert_schema_conform(200)
      expect(response.parsed_body).to eq("domain" => "nytimes.com", "deleted_article_count" => 2,
                                         "deleted_saved_article_count" => 1)
      expect([Article.count, ExcludedSite.count]).to eq([3, 0])
    end

    it "登録済みか、ドメインの形が正しくなければ 400 を返すこと" do
      ExcludedSite.create!(domain: "nytimes.com")

      get "#{path}/deletion_preview", params: { domain: "www.nytimes.com" }
      assert_schema_conform(400)
      expect(response.parsed_body.dig("error", "message")).to eq("nytimes.com はすでに除外しています")

      get "#{path}/deletion_preview", params: { domain: "com" }
      assert_schema_conform(400)
    end
  end
end
