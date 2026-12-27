RSpec.describe "/api/v1/source/sources", type: :request do
  let(:headers) { { "Origin" => "http://www.example.com" } }
  let(:attributes) { { name: "Ruby", url: "https://example.com/feed" } }

  def error_message
    response.parsed_body.dig("error", "message")
  end

  it "GET は、登録した順に取得の状況を返すこと" do
    create_source(name: "a")
    create_source(name: "b", url: "https://example.org", last_error: "失敗", failure_count: 1,
                  fetch_queued_at: Time.current)

    get "/api/v1/source/sources"

    assert_schema_conform(200)
    expect(response.parsed_body["sources"]).to match(
      [include("name" => "a", "last_error" => nil, "fetching" => false),
       include("name" => "b", "last_error" => "失敗", "fetching" => true)]
    )
  end

  it "GET /:id は1件を返し、なければ 404 を返すこと" do
    source = create_source

    get "/api/v1/source/sources/#{source.id}"
    assert_schema_conform(200)

    get "/api/v1/source/sources/0"
    assert_schema_conform(404)
  end

  describe "POST" do
    it "登録すること" do
      post "/api/v1/source/sources", params: attributes.merge(fetch_interval_minutes: 60), headers:, as: :json

      assert_schema_conform(201)
      expect(Source.sole).to have_attributes(name: "Ruby", fetch_interval_minutes: 60, enabled: true,
                                             trending: false)
    end

    it "Hacker News を登録し、同じ条件には 409 を返すこと" do
      hacker_news = { name: "HN", fetch_method: "hacker_news", search_query: "ruby", search_attribute: "url",
                      min_points: 10 }

      post "/api/v1/source/sources", params: hacker_news, headers:, as: :json

      assert_schema_conform(201)
      expect(response.parsed_body).to include("fetch_method" => "hacker_news", "search_query" => "ruby",
                                              "search_attribute" => "url", "min_points" => 10,
                                              "read_article_pages" => true)

      post "/api/v1/source/sources", params: hacker_news, headers:, as: :json

      assert_schema_conform(409)
    end

    it "Web ページを登録すること" do
      html = { name: "ニュース", fetch_method: "html", url: "https://example.com/news", link_selector: "main li a" }

      post "/api/v1/source/sources", params: html, headers:, as: :json

      assert_schema_conform(201)
      expect(response.parsed_body).to include("fetch_method" => "html", "url" => "https://example.com/news",
                                              "link_selector" => "main li a", "read_article_pages" => true)
    end

    it "不正な入力には、理由を付けて 400 を返すこと" do
      post "/api/v1/source/sources", params: attributes.merge(url: "example"), headers:, as: :json

      assert_response_schema_confirm(400)
      expect(error_message).to eq("URL は http:// か https:// で始めてください")
    end

    it "登録済みの URL には 409 を返すこと" do
      create_source(url: attributes[:url])

      post "/api/v1/source/sources", params: attributes, headers:, as: :json

      assert_schema_conform(409)
      expect(error_message).to eq("すでに登録されています")
    end
  end

  describe "PATCH" do
    it "送った項目だけを変えること" do
      source = create_source(fetch_interval_minutes: 60)
      attributes = { enabled: false, fetch_interval_minutes: nil, read_article_pages: false, trending: true }

      patch "/api/v1/source/sources/#{source.id}", params: attributes, headers:, as: :json

      assert_schema_conform(200)
      expect(source.reload).to have_attributes(name: "情報源", enabled: false, fetch_interval_minutes: nil,
                                               read_article_pages: false, trending: true)
    end

    it "Hacker News の検索語を外せること" do
      source = create_source(fetch_method: "hacker_news", search_query: "ruby", min_points: 10)

      patch "/api/v1/source/sources/#{source.id}", params: { search_query: nil }, headers:, as: :json

      assert_schema_conform(200)
      expect(source.reload).to have_attributes(search_query: nil, min_points: 10)
    end

    it "不正な入力には 400 を返すこと" do
      patch "/api/v1/source/sources/#{create_source.id}", params: { fetch_interval_minutes: 5 }, headers:, as: :json

      assert_response_schema_confirm(400)
    end
  end

  describe "POST /:id/fetch" do
    it "取得を登録し、取得中として返すこと" do
      source = create_source(next_fetch_at: 1.day.from_now)

      post "/api/v1/source/sources/#{source.id}/fetch", headers: headers

      assert_schema_conform(202)
      expect(response.parsed_body["fetching"]).to be(true)
      expect(SolidQueue::Job.count).to eq(1)
    end

    it "休止中なら 400 を返すこと" do
      post "/api/v1/source/sources/#{create_source(enabled: false).id}/fetch", headers: headers

      assert_schema_conform(400)
      expect(SolidQueue::Job.count).to eq(0)
    end
  end

  describe "DELETE /:id" do
    let(:source) { create_source }

    before do
      create_article(source)
      create_article(source, create_source(url: "https://example.org"))
    end

    it "消える記事、そのうち取っておいた記事、残る記事の件数を、何も消さずに返すこと" do
      create_article(source, saved_at: Time.current)
      Entry.where.not(source:).sole.article.update!(saved_at: Time.current)

      get "/api/v1/source/sources/#{source.id}/deletion_preview"

      assert_schema_conform(200)
      expect(response.parsed_body).to eq("deleted_article_count" => 2, "deleted_saved_article_count" => 1,
                                         "kept_article_count" => 1)
      expect(Article.count).to eq(3)
    end

    it "消すこと" do
      delete "/api/v1/source/sources/#{source.id}", headers: headers

      assert_schema_conform(204)
      expect(Source.exists?(source.id)).to be(false)
    end

    it "なければ 404 を返すこと" do
      delete "/api/v1/source/sources/0", headers: headers
      assert_schema_conform(404)

      get "/api/v1/source/sources/0/deletion_preview"
      assert_schema_conform(404)
    end
  end
end
