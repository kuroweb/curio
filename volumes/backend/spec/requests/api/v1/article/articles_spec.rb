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
               "fields" => [], "match_excerpt" => nil,
               "read" => true, "saved" => false, "social_counts" => [],
               "sources" => [{ "id" => source.id, "name" => "Ruby" }])]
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

  it "GET は、受け取った数だけを、決まった順で返すこと" do
    article = create_article(source)
    { hacker_news_point: 300, hatena_bookmark: 0, zenn_like: nil }.each do |kind, count|
      article.social_counts.create!(kind:, count:)
    end

    get "/api/v1/article/articles"

    assert_schema_conform(200)
    expect(response.parsed_body["articles"].sole["social_counts"])
      .to eq([{ "kind" => "hatena_bookmark", "count" => 0 }, { "kind" => "hacker_news_point", "count" => 300 }])
  end

  it "GET は、query の言葉を含む記事に絞ること" do
    article = create_article(source, title: "全文検索")
    create_article(source, title: "別の話")
    Article.find_each { |record| Article::SearchText::Writer.call(record) }

    get "/api/v1/article/articles", params: { query: "検索" }

    assert_schema_conform(200)
    expect(response.parsed_body["articles"].pluck("id")).to eq([article.id])
  end

  it "GET は、一覧に出す文章に query の言葉がない記事に、本文の抜き出しを付けること" do
    in_body, in_title = %w[別の話 全文検索].map { |title| create_article(source, title:) }
    ArticleContent.create!(article: in_body, body: "索引と検索の話")
    Article.find_each { |record| Article::SearchText::Writer.call(record) }

    get "/api/v1/article/articles", params: { query: "検索" }

    assert_schema_conform(200)
    expect(response.parsed_body["articles"].to_h { |item| item.values_at("id", "match_excerpt") })
      .to eq(in_body.id => "索引と検索の話", in_title.id => nil)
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

  it "GET は、tab_id のタブに入る記事に絞ること" do
    article, = Array.new(2) { create_article(source) }
    tab = create_tab(fields: [create_field("料理", article)])

    get "/api/v1/article/articles", params: { tab_id: tab.id }

    assert_schema_conform(200)
    expect(response.parsed_body["articles"].pluck("id")).to eq([article.id])
  end

  it "GET は、不正な指定に 400 を返すこと" do
    [{ source_id: "a" }, { field_id: "a" }, { tab_id: "a" }, { source_id: "9" * 30 }, { cursor: "a" },
     { query: "a" * 101 }, { cursor: "2026-13-01T00:00:00.000000Z_1" }].each do |params|
      get("/api/v1/article/articles", params:)

      assert_response_schema_confirm(400)
    end
  end

  it "GET は、付けた順のタグを返し、絞り込めること" do
    article, = Array.new(2) { create_article(source) }
    later, first = %w[料理 園芸].map { |name| Field.create!(name:, normalized_name: name) }
    article.article_fields.create!(field: later, position: 2)
    article.article_fields.create!(field: first, position: 1)

    get "/api/v1/article/articles", params: { field_id: later.id }

    assert_schema_conform(200)
    expect(response.parsed_body["articles"].sole)
      .to include("id" => article.id, "digest" => nil,
                  "fields" => [{ "id" => first.id, "name" => "園芸" }, { "id" => later.id, "name" => "料理" }])
  end

  describe "GET /api/v1/article/articles/:id" do
    it "一覧と同じ項目に本文を付けて返し、既読にしないこと" do
      article = create_article(source, title: "題名")
      ArticleContent.create!(article:, body: "1行の本文", body_html: "<h2>見出し</h2><p>#{'あ' * 19_997}</p>")

      get "/api/v1/article/articles/#{article.id}"

      assert_schema_conform(200)
      expect(response.parsed_body).to include("id" => article.id, "title" => "題名", "read" => false,
                                              "body" => start_with("<h2>見出し</h2>"), "body_truncated" => true)
      expect(article.reload.read_at).to be_nil
    end

    it "調べた画像の大きさを、保存した本文を変えずに、書いていない画像にだけ足すこと" do
      article = create_article(source)
      html = '<figure><img src="https://example.com/a.png?w=1&amp;h=2" alt="図"></figure>' \
             '<figure><img src="https://example.com/b.png" alt=""></figure>'
      content = ArticleContent.create!(article:, page_body_html: html)
      article.images.create!(url: "https://example.com/a.png?w=1&h=2", width: 800, height: 600)
      article.images.create!(url: "https://example.com/b.png")

      get "/api/v1/article/articles/#{article.id}"

      assert_schema_conform(200)
      expect(response.parsed_body["body"]).to eq(html.sub('alt="図"', 'alt="図" width="800" height="600"'))
      expect(content.reload.page_body_html).to eq(html)
    end

    it "調べた画像が小さければ、説明ごと除くこと" do
      article = create_article(source)
      figures = %w[icon banner].map do |name|
        %(<figure><img src="https://example.com/#{name}.png" alt=""><figcaption>#{name}</figcaption></figure>)
      end
      ArticleContent.create!(article:, page_body_html: "<p>文</p>#{figures.join}")
      article.images.create!(url: "https://example.com/icon.png", width: 149, height: 149)
      article.images.create!(url: "https://example.com/banner.png", width: 150, height: 20)

      get "/api/v1/article/articles/#{article.id}"

      expect(response.parsed_body["body"])
        .to eq('<p>文</p><figure><img src="https://example.com/banner.png" alt="" width="150" height="20">' \
               "<figcaption>banner</figcaption></figure>")
    end

    it "本文を取れていなければ、本文に null を返すこと" do
      get "/api/v1/article/articles/#{create_article(source).id}"

      assert_schema_conform(200)
      expect(response.parsed_body).to include("body" => nil, "body_truncated" => false)
    end

    it "記事がなければ 404 を返すこと" do
      get "/api/v1/article/articles/1"

      assert_schema_conform(404)
    end
  end
end
