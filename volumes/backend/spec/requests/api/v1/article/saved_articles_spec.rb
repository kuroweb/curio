RSpec.describe "/api/v1/article/saved_articles", type: :request do
  let(:headers) { { "Origin" => "http://www.example.com" } }
  let(:article) { create_article(create_source) }

  before { freeze_time }

  it "PUT は、既読を変えずに取っておき、繰り返しても取っておいた日時を変えないこと" do
    put("/api/v1/article/saved_articles/#{article.id}", headers:)
    assert_schema_conform(204)

    travel(1.minute) { put("/api/v1/article/saved_articles/#{article.id}", headers:) }

    assert_schema_conform(204)
    expect(article.reload).to have_attributes(saved_at: Time.current, read_at: nil)
    expect(Reaction.count).to eq(0)
  end

  it "DELETE は外し、取っておいていない記事でも 204 を返すこと" do
    article.update!(saved_at: Time.current)

    2.times do
      delete("/api/v1/article/saved_articles/#{article.id}", headers:)
      assert_schema_conform(204)
    end

    expect(article.reload.saved_at).to be_nil
  end

  it "PUT と DELETE は、なくなった記事に 404 を返すこと" do
    %i[put delete].each do |method|
      public_send(method, "/api/v1/article/saved_articles/0", headers:)
      assert_schema_conform(404)
    end
  end

  it "GET は、取っておいた記事だけを返すこと" do
    article.update!(saved_at: Time.current, read_at: Time.current)
    create_article

    get "/api/v1/article/saved_articles"

    assert_schema_conform(200)
    expect(response.parsed_body).to match("articles" => [include("id" => article.id, "saved" => true, "read" => true)],
                                          "next_cursor" => nil)
  end

  it "GET は、不正な cursor に 400 を返すこと" do
    get "/api/v1/article/saved_articles", params: { cursor: "a" }

    assert_response_schema_confirm(400)
  end
end
