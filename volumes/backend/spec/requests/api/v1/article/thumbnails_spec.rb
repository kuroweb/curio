RSpec.describe "/api/v1/article/articles/:article_id/thumbnail", type: :request do
  let(:source) { create_source }

  def create_thumbnail(source: self.source, digest: "a")
    ArticleThumbnail.create!(article: create_article(source), image: "RIFF", original_digest: digest).article
  end

  def thumbnail_urls
    get "/api/v1/article/articles"
    assert_schema_conform(200)
    response.parsed_body["articles"].to_h { |article| [article["id"], article["thumbnail_url"]] }
  end

  it "GET は、一覧が返すパスで画像を返し、ブラウザに保存させること" do
    article = create_thumbnail

    get thumbnail_urls.fetch(article.id)

    expect(response).to have_http_status(200)
    expect(response.media_type).to eq("image/webp")
    expect(response.body).to eq("RIFF")
    expect(response.headers["Cache-Control"]).to eq("max-age=86400, private")
  end

  it "同じ情報源の複数の記事で使い回されている画像は、どの記事でも出さないこと" do
    shared = Array.new(2) { create_thumbnail }
    other = create_thumbnail(source: create_source(url: "https://example.org"))
    own = create_thumbnail(digest: "b")

    expect(thumbnail_urls.compact.keys).to contain_exactly(other.id, own.id)

    get "/api/v1/article/articles/#{shared.first.id}/thumbnail"
    assert_schema_conform(404)
  end

  it "GET は、画像のない記事に 404 を返すこと" do
    get "/api/v1/article/articles/#{create_article(source).id}/thumbnail"

    assert_schema_conform(404)
  end
end
