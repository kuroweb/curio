RSpec.describe "/api/v1/article/articles", type: :request do
  let(:source) { create_source(name: "Ruby") }

  it "GET は、情報源と既読かどうかを付けて返すこと" do
    article = create_article(source, title: "題名", read_at: Time.current)

    ArticlePreview.create!(article:, excerpt: "冒頭")

    get "/api/v1/article/articles", params: { source_id: source.id, unread: false }

    assert_schema_conform(200)
    expect(response.parsed_body["articles"]).to match(
      [include("id" => article.id, "title" => "題名", "url" => "https://example.com/#{article.id}", "published_at" => nil,
               "excerpt" => "冒頭", "digest" => nil, "thumbnail_url" => nil,
               "read" => true, "saved" => false, "sources" => [{ "id" => source.id, "name" => "Ruby" }])]
    )
  end

  it "GET は、書けた要点だけを返すこと" do
    written, unwritten = Array.new(2) { create_article(source) }
    ArticleDigest.create!(article: written, title: "訳した題名", summary: "要点")
    ArticleDigest.create!(article: unwritten, finished_at: Time.current)

    get "/api/v1/article/articles"

    assert_schema_conform(200)
    expect(response.parsed_body["articles"].pluck("digest"))
      .to eq([nil, { "title" => "訳した題名", "summary" => "要点" }])
  end

  it "GET は、query の言葉を含む記事に絞ること" do
    article = create_article(source, title: "全文検索")
    create_article(source, title: "別の話")
    Article.find_each { |record| Article::SearchText::Writer.call(record) }

    get "/api/v1/article/articles", params: { query: "検索" }

    assert_schema_conform(200)
    expect(response.parsed_body["articles"].pluck("id")).to eq([article.id])
  end

  it "GET は、next_cursor で続きを返すこと" do
    51.times { create_article(source) }

    get "/api/v1/article/articles"
    cursor = response.parsed_body["next_cursor"]
    get "/api/v1/article/articles", params: { cursor: }

    assert_schema_conform(200)
    expect(response.parsed_body["articles"].size).to eq(1)
    expect(response.parsed_body["next_cursor"]).to be_nil
  end

  it "GET は、不正な指定に 400 を返すこと" do
    [{ source_id: "a" }, { source_id: "9" * 30 }, { cursor: "a" }, { query: "a" * 101 },
     { cursor: "2026-13-01T00:00:00.000000Z_1" }].each do |params|
      get("/api/v1/article/articles", params:)

      assert_response_schema_confirm(400)
    end
  end
end
