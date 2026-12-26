RSpec.describe "/api/v1/feedback/reactions", type: :request do
  let(:headers) { { "Origin" => "http://www.example.com" } }
  let(:article) { create_article }

  it "POST は、反応を残して既読にすること" do
    post "/api/v1/feedback/reactions", params: { article_id: article.id, kind: "opened" }, headers:, as: :json

    assert_schema_conform(201)
    expect(article.reload.read_at).to be_present
  end

  it "POST は、なくなった記事に 404 を返すこと" do
    post "/api/v1/feedback/reactions", params: { article_id: 0, kind: "read" }, headers:, as: :json

    assert_schema_conform(404)
  end

  it "POST は、決まった種類でなければ 400 を返すこと" do
    post "/api/v1/feedback/reactions", params: { article_id: article.id, kind: "like" }, headers:, as: :json

    assert_response_schema_confirm(400)
    expect(Reaction.count).to eq(0)
  end
end
