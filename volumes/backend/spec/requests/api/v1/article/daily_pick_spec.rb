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

  describe "紙面" do
    let(:today) { Date.new(2026, 1, 2) }
    let(:source) { create_source }

    def get_daily_pick # rubocop:disable Naming/AccessorMethodName
      get "/api/v1/article/daily_pick"
      assert_schema_conform(200)
      response.parsed_body
    end

    it "GET は、今日の紙面がまだなければ、前の日の紙面を返さず、まだ組んでいないと返すこと" do
      Edition.create!(issued_on: today - 1, status: :published)

      expect(get_daily_pick).to include("edition_status" => "waiting", "edition" => nil)
    end

    it "GET は、組み終えていなければ、紙面の代わりに理由を返すこと" do
      edition = Edition.create!(issued_on: today, status: :composing)

      %w[composing not_configured limit_reached failed].each do |status|
        edition.update!(status:)
        expect(get_daily_pick).to include("edition_status" => status, "edition" => nil)
      end
    end

    it "GET は、組み終えた紙面を、話題の順、代表の記事の順に返すこと" do
      articles = Array.new(5) { create_article(source) }
      edition = Edition.create!(issued_on: today, status: :published)
      brief = edition.topics.create!(section: "brief", position: 2, headline: "短信")
      front = edition.topics.create!(section: "front", position: 1, headline: "一面", summary: "要約", reason: "理由")
      [[front, 2], [front, 1], [brief, 1], [nil, nil]].each_with_index do |(edition_topic, position), index|
        edition.edition_articles.create!(article: articles[index], edition_topic:, position:)
      end
      edition.edition_articles.create!(article: articles[4], omitted: true)

      body = get_daily_pick.fetch("edition")

      expect(body).to include("candidate_count" => 4, "omitted_count" => 1)
      expect(body["topics"].map { |topic| [topic["headline"], topic["articles"].pluck("id")] })
        .to eq([["一面", [articles[1].id, articles[0].id]], ["短信", [articles[2].id]]])
      expect(body["dropped_articles"].pluck("id")).to eq([articles[3].id])
    end

    it "GET は、載せた記事が情報源と一緒に消えた話題を返さないこと" do
      edition = Edition.create!(issued_on: today, status: :published)
      edition_topic = edition.topics.create!(section: "main", position: 1, headline: "見出し")
      edition.edition_articles.create!(article: create_article(source), edition_topic:, position: 1)
      Source::Remover.call(source)

      expect(get_daily_pick.fetch("edition")).to include("candidate_count" => 0, "topics" => [])
    end
  end
end
