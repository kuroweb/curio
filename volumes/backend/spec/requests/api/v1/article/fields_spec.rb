RSpec.describe "/api/v1/article/fields", type: :request do
  it "GET は、記事がまだない足したばかりの分野を返し、除外した分野を返さないこと" do
    field = create_field("料理")
    create_field("園芸", create_article, excluded: true)

    get "/api/v1/article/fields"

    assert_schema_conform(200)
    expect(response.parsed_body["fields"]).to eq([{ "id" => field.id, "name" => "料理" }])
  end

  it "GET は、30日以内の記事に付いた分野だけを名前の順に返すこと" do
    second, first, old = %w[beta Alpha old].map { |name| create_field(name, created_at: 31.days.ago) }
    [second, first].each { |field| create_article.article_fields.create!(field:, position: 1) }
    create_article(published_at: 31.days.ago).article_fields.create!(field: old, position: 1)

    get "/api/v1/article/fields"

    assert_schema_conform(200)
    expect(response.parsed_body["fields"]).to eq([{ "id" => first.id, "name" => "Alpha" },
                                                  { "id" => second.id, "name" => "beta" }])
  end
end
