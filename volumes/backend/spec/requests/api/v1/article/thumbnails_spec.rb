RSpec.describe "/api/v1/article/articles/:article_id/thumbnail", type: :request do
  let(:article) { create_article(create_source) }

  it "GET は、一覧が返すパスで画像を返し、ブラウザに保存させること" do
    ArticleThumbnail.create!(article:, image: "RIFF", original_digest: "a")
    get "/api/v1/article/articles"
    assert_schema_conform(200)

    get response.parsed_body.dig("articles", 0, "thumbnail_url")

    expect(response).to have_http_status(200)
    expect(response.media_type).to eq("image/webp")
    expect(response.body).to eq("RIFF")
    expect(response.headers["Cache-Control"]).to eq("max-age=86400, private")
  end

  it "GET は、画像のない記事に 404 を返すこと" do
    get "/api/v1/article/articles/#{article.id}/thumbnail"

    assert_schema_conform(404)
  end
end
