RSpec.describe "/api/v1/article/daily_pick", type: :request do
  before { travel_to(Time.utc(2026, 1, 1, 15)) }

  it "GET は、日本時間の今日の分だけを、選んだ順に返すこと" do
    source = create_source
    articles = Array.new(3) { create_article(source) }
    DailyPick.create!(article: articles[0], picked_on: Date.new(2026, 1, 2), position: 2)
    DailyPick.create!(article: articles[1], picked_on: Date.new(2026, 1, 2), position: 1)
    DailyPick.create!(article: articles[2], picked_on: Date.new(2026, 1, 1), position: 1)

    get "/api/v1/article/daily_pick"

    assert_schema_conform(200)
    expect(response.parsed_body["date"]).to eq("2026-01-02")
    expect(response.parsed_body["articles"].pluck("id")).to eq([articles[1].id, articles[0].id])
  end

  it "GET は、選んだ記事がなくても選ばずに、空で返すこと" do
    create_article(create_source)

    get "/api/v1/article/daily_pick"

    assert_schema_conform(200)
    expect(response.parsed_body["articles"]).to eq([])
    expect(DailyPick.count).to eq(0)
  end
end
