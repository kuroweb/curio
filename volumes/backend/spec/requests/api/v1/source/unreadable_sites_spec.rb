RSpec.describe "/api/v1/source/unreadable_sites", type: :request do
  it "GET は、読めなかったサイトを返し、除外すると出さないこと" do
    article = create_article(create_source, normalized_url: "https://www.nytimes.com/1")
    ArticlePreview.create!(article:, page_error: "HTTP 403")

    get "/api/v1/source/unreadable_sites"

    assert_schema_conform(200)
    expect(response.parsed_body).to eq("unreadable_sites" => [{ "domain" => "nytimes.com", "article_count" => 1 }])

    ExcludedSite::Writer.call("nytimes.com")
    get "/api/v1/source/unreadable_sites"

    expect(response.parsed_body).to eq("unreadable_sites" => [])
  end
end
