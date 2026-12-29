RSpec.describe "/api/v1/article/managed_fields", type: :request do
  let(:headers) { { "Origin" => "http://www.example.com" } }
  let(:path) { "/api/v1/article/managed_fields" }

  it "GET は、有効な分野、最近の記事にない分野、外した分野を、記事の数と前の名前を付けて返すこと" do
    active = create_field("beta", create_article, create_article(published_at: 31.days.ago))
    active.aliases.create!(name: "Old Beta", normalized_name: "oldbeta")
    inactive = create_field("Alpha", create_article(published_at: 31.days.ago))
    excluded = create_field("gamma", create_article, excluded_at: Time.current)

    get path

    assert_schema_conform(200)
    expect(response.parsed_body["fields"]).to eq(
      [{ "id" => inactive.id, "name" => "Alpha", "state" => "inactive", "article_count" => 1, "aliases" => [] },
       { "id" => active.id, "name" => "beta", "state" => "active", "article_count" => 2, "aliases" => ["Old Beta"] },
       { "id" => excluded.id, "name" => "gamma", "state" => "excluded", "article_count" => 1, "aliases" => [] }]
    )
  end

  it "PATCH は、名前を変えること" do
    field = create_field("調理")

    patch("#{path}/#{field.id}", params: { name: "料理" }, headers:, as: :json)

    assert_schema_conform(204)
    expect(field.reload.name).to eq("料理")
  end

  it "PATCH は、ほかの分野と同じ名前と、名前がない要求に 400 を返すこと" do
    field = create_field("調理")
    create_field("料理")

    [{ name: "料理" }, {}].each do |params|
      patch("#{path}/#{field.id}", params:, headers:, as: :json)
      assert_response_schema_confirm(400)
    end
  end

  it "merge は、記事を付け替えて、元の分野を消すこと" do
    article = create_article
    field = create_field("調理", article)
    into = create_field("料理")

    post("#{path}/#{field.id}/merge", params: { into_id: into.id }, headers:, as: :json)

    assert_schema_conform(204)
    expect(article.reload.fields).to eq([into])
  end

  it "merge は、同じ分野に 400 を返すこと" do
    field = create_field("調理")

    post("#{path}/#{field.id}/merge", params: { into_id: field.id }, headers:, as: :json)

    assert_schema_conform(400)
  end

  it "exclusion の PUT は、記事のラベルから外し、DELETE は、元の順番で戻すこと。どちらも繰り返せること" do
    article = create_article
    field = create_field("料理", article)
    create_field("園芸", article)

    2.times do
      put("#{path}/#{field.id}/exclusion", headers:)
      assert_schema_conform(204)
    end
    get "/api/v1/article/articles"
    expect(response.parsed_body.dig("articles", 0, "fields").pluck("name")).to eq(["園芸"])

    2.times do
      delete("#{path}/#{field.id}/exclusion", headers:)
      assert_schema_conform(204)
    end
    expect(field_names(article)).to eq(%w[料理 園芸])
  end

  it "なくなった分野に 404 を返すこと" do
    field = create_field("料理")

    patch("#{path}/0", params: { name: "園芸" }, headers:, as: :json)
    assert_schema_conform(404)
    post("#{path}/#{field.id}/merge", params: { into_id: 0 }, headers:, as: :json)
    assert_schema_conform(404)
    %i[put delete].each do |method|
      public_send(method, "#{path}/0/exclusion", headers:)
      assert_schema_conform(404)
    end
  end

  it "別のサイトからの要求では変えないこと" do
    field = create_field("料理")

    put("#{path}/#{field.id}/exclusion", headers: { "Origin" => "https://evil.example" })

    expect(response).to have_http_status(:forbidden)
    expect(field.reload).not_to be_excluded
  end
end
