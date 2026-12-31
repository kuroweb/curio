RSpec.describe "/api/v1/article/managed_fields", type: :request do
  let(:headers) { { "Origin" => "http://www.example.com" } }
  let(:path) { "/api/v1/article/managed_fields" }

  it "GET は、LLM に渡さないタグと除外したタグも、記事の数を付けて名前の順に返すこと" do
    old = create_article(published_at: 31.days.ago)
    active = create_field("beta", create_article, old, created_at: 31.days.ago)
    inactive = create_field("Alpha", old, created_at: 31.days.ago)
    added = create_field("delta")
    excluded = create_field("gamma", create_article, excluded: true)

    get path

    assert_schema_conform(200)
    expect(response.parsed_body["fields"]).to eq(
      [{ "id" => inactive.id, "name" => "Alpha", "active" => false, "excluded" => false, "article_count" => 1 },
       { "id" => active.id, "name" => "beta", "active" => true, "excluded" => false, "article_count" => 2 },
       { "id" => added.id, "name" => "delta", "active" => true, "excluded" => false, "article_count" => 0 },
       { "id" => excluded.id, "name" => "gamma", "active" => false, "excluded" => true, "article_count" => 1 }]
    )
  end

  it "POST は、タグを足すこと" do
    post(path, params: { name: "料理" }, headers:, as: :json)

    assert_schema_conform(201)
    expect(response.parsed_body).to eq("id" => Field.sole.id, "name" => "料理")
  end

  it "PATCH は、名前を変え、除外し、戻すこと" do
    field = create_field("料理")

    [{ name: "食" }, { excluded: true }, { excluded: false }].each do |params|
      patch("#{path}/#{field.id}", params:, headers:, as: :json)
      assert_schema_conform(200)
      expect(field.reload).to have_attributes(params)
    end
  end

  it "POST と PATCH は、除外したタグも含めて、表記だけが違う名前に 409 を返し、何も変えないこと" do
    create_field("Home Cooking", excluded: true)
    field = create_field("料理")

    post(path, params: { name: "ｈｏｍｅcooking" }, headers:, as: :json)
    assert_schema_conform(409)
    patch("#{path}/#{field.id}", params: { name: "ｈｏｍｅcooking" }, headers:, as: :json)
    assert_schema_conform(409)
    expect(Field.pluck(:name)).to contain_exactly("Home Cooking", "料理")
  end

  it "POST と PATCH は、正しくない値に 400 を返すこと" do
    field = create_field("料理")

    post(path, params: {}, headers:, as: :json)
    assert_response_schema_confirm(400)
    [{ name: "" }, { excluded: nil }].each do |params|
      patch("#{path}/#{field.id}", params:, headers:, as: :json)
      assert_response_schema_confirm(400)
    end
  end

  it "PATCH は、なくなったタグに 404 を返すこと" do
    patch("#{path}/0", params: { name: "園芸" }, headers:, as: :json)

    assert_schema_conform(404)
  end
end
