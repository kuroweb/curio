RSpec.describe "/api/v1/article/editions", type: :request do
  let(:date) { Date.new(2026, 1, 2) }
  let(:source) { create_source }

  def get_latest # rubocop:disable Naming/AccessorMethodName
    get "/api/v1/article/editions/latest"
    assert_schema_conform(200)
    response.parsed_body.fetch("edition")
  end

  it "GET latest は、組み終えた最新の紙面を、その日付とともに返すこと" do
    [date - 2, date - 1].each { |issued_on| Edition.create!(issued_on:, status: :published) }
    latest = Edition.create!(issued_on: date, status: :composing)

    %w[composing not_configured failed].each do |status|
      latest.update!(status:)
      expect(get_latest).to include("issued_on" => "2026-01-01", "topics" => [])
    end
    latest.published!
    expect(get_latest).to include("issued_on" => "2026-01-02")
  end

  it "GET latest は、組み終えた紙面がまだなければ、null を返すこと" do
    Edition.create!(issued_on: date, status: :failed)

    expect(get_latest).to be_nil
  end

  it "GET latest は、載せた記事だけを、話題の順、代表の記事の順に返すこと" do
    articles = Array.new(5) { create_article(source) }
    edition = Edition.create!(issued_on: date, status: :published)
    brief = edition.topics.create!(section: "brief", position: 2, headline: "短信")
    front = edition.topics.create!(section: "front", position: 1, headline: "一面", summary: "要約", reason: "理由")
    [[front, 2], [front, 1], [brief, 1], [nil, nil]].each_with_index do |(edition_topic, position), index|
      edition.edition_articles.create!(article: articles[index], edition_topic:, position:)
    end
    edition.edition_articles.create!(article: articles[4], omitted: true)

    expect(get_latest["topics"].map { |topic| [topic["headline"], topic["articles"].pluck("id")] })
      .to eq([["一面", [articles[1].id, articles[0].id]], ["短信", [articles[2].id]]])
  end

  it "GET latest は、載せた記事が情報源と一緒に消えた話題を返さないこと" do
    edition = Edition.create!(issued_on: date, status: :published)
    edition_topic = edition.topics.create!(section: "main", position: 1, headline: "見出し")
    edition.edition_articles.create!(article: create_article(source), edition_topic:, position: 1)
    Source::Remover.call(source)

    expect(get_latest["topics"]).to eq([])
  end

  it "GET は、日付の紙面を、組み終えた紙面だけをたどった前後の日付とともに返すこと" do
    { 5 => :published, 4 => :failed, 3 => :published, 1 => :composing, 0 => :published }.each do |days, status|
      Edition.create!(issued_on: date - days, status:)
    end

    get "/api/v1/article/editions/2025-12-30"

    assert_schema_conform(200)
    expect(response.parsed_body).to eq("issued_on" => "2025-12-30", "previous_issued_on" => "2025-12-28",
                                       "next_issued_on" => "2026-01-02", "topics" => [])
  end

  it "GET は、端の紙面では、前か後の日付を null で返すこと" do
    Edition.create!(issued_on: date, status: :published)

    get "/api/v1/article/editions/2026-01-02"

    assert_schema_conform(200)
    expect(response.parsed_body).to include("previous_issued_on" => nil, "next_issued_on" => nil)
  end

  it "GET は、紙面を組めなかった日と、紙面のない日と、日付でない値なら、404 を返すこと" do
    Edition.create!(issued_on: date, status: :failed)

    %w[2026-01-02 2026-01-01 2026-02-30 abc].each do |issued_on|
      get "/api/v1/article/editions/#{issued_on}"
      assert_response_schema_confirm(404)
    end
  end

  describe "GET 一覧" do
    def create_edition(issued_on)
      edition = Edition.create!(issued_on:, status: :published)
      topics = %w[front brief].map.with_index(1) do |section, position|
        edition.topics.create!(section:, position:, headline: section).tap do |edition_topic|
          article = create_article(create_source(url: "https://example.com/#{SecureRandom.hex}"))
          ArticlePreview.create!(article:, excerpt: "冒頭")
          edition.edition_articles.create!(article:, edition_topic:, position: 1)
        end
      end
      [topics, topics.first.articles.sole]
    end

    def count_queries(&)
      count = 0
      counter = ->(event) { count += 1 unless event.payload[:name] == "SCHEMA" }
      ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &)
      count
    end

    it "紙面の日付、先頭の見出し、話題、代表の記事を返すこと" do
      topics, lead_article = create_edition(date)

      get "/api/v1/article/editions"

      assert_schema_conform(200)
      expect(response.parsed_body["editions"].sole).to match(
        "issued_on" => "2026-01-02", "headline" => "front",
        "topics" => topics.map { |topic| topic.slice(:id, :section, :headline) },
        "lead_article" => include("id" => lead_article.id, "excerpt" => "冒頭", "url" => lead_article.url)
      )
    end

    it "話題がない紙面では、見出しと代表の記事を null、話題を空で返すこと" do
      Edition.create!(issued_on: date, status: :published)

      get "/api/v1/article/editions"

      assert_schema_conform(200)
      expect(response.parsed_body)
        .to eq("editions" => [{ "issued_on" => "2026-01-02", "headline" => nil, "topics" => [],
                                "lead_article" => nil }], "next_cursor" => nil)
    end

    it "紙面が増えても、クエリの数が増えないこと" do
      create_edition(date)
      count = count_queries { get "/api/v1/article/editions" }

      3.times { |days| create_edition(date - days - 1) }

      expect(count).to be_positive
      expect(count_queries { get "/api/v1/article/editions" }).to eq(count)
      expect(response.parsed_body["editions"].pluck("lead_article")).to all(be_present)
    end
  end

  it "GET 一覧は、続きの位置が正しくなければ 400 を返すこと" do
    %w[abc 2026-13-01].each do |cursor|
      get "/api/v1/article/editions", params: { cursor: }
      assert_schema_conform(400)
    end
  end
end
