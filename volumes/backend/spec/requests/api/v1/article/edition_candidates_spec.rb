RSpec.describe "/api/v1/article/editions/{issued_on}/candidates", type: :request do
  let(:source) { create_source }
  let(:base_time) { Edition.opening_time(Date.new(2026, 1, 2)) }

  before { travel_to(base_time + 3.days) }

  it "GET は、その日付の候補を新しい順に、渡さない記事の件数とともに返し、LLM を呼ばず何も変えないこと" do
    stub_const("Article::Edition::CandidateSelector::SIZE", 2)
    articles = [3, 2, 1].map { |hours| create_article(source, published_at: base_time - hours.hours) }
    create_article(source, published_at: base_time + 1.hour)

    get "/api/v1/article/editions/2026-01-02/candidates"

    assert_schema_conform(200)
    expect(response.parsed_body["articles"].pluck("id")).to eq([articles[2].id, articles[1].id])
    expect(response.parsed_body["omitted_count"]).to eq(1)
    expect([Edition, LlmCall, EditionRecomposition].sum(&:count)).to eq(0)
  end

  it "GET は、今日より後の日付なら、理由とともに 400 を返すこと" do
    get "/api/v1/article/editions/2026-01-06/candidates"

    assert_response_schema_confirm(400)
    expect(response.parsed_body.dig("error", "message")).to eq("今日より後の日付は指定できません")
  end
end
