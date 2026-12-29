RSpec.describe "/api/v1/article/fields", type: :request do
  it "GET は、外した分野を返さないこと" do
    create_field("料理", create_article, excluded_at: Time.current)

    get "/api/v1/article/fields"

    assert_schema_conform(200)
    expect(response.parsed_body).to eq("fields" => [])
  end

  it "GET は、30日以内の記事に付いた分野だけを名前の順に返すこと" do
    second, first, old = %w[beta Alpha old].map { |name| Field.create!(name:, normalized_name: Field.normalize(name)) }
    [second, first].each { |field| create_article.article_fields.create!(field:, position: 1) }
    create_article(published_at: 31.days.ago).article_fields.create!(field: old, position: 1)

    get "/api/v1/article/fields"

    assert_schema_conform(200)
    expect(response.parsed_body["fields"]).to eq([{ "id" => first.id, "name" => "Alpha" },
                                                  { "id" => second.id, "name" => "beta" }])
  end
end
