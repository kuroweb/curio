RSpec.describe "/api/v1/article/edition", type: :request do
  let(:date) { Date.new(2026, 1, 2) }
  let(:source) { create_source }

  def get_edition # rubocop:disable Naming/AccessorMethodName
    get "/api/v1/article/edition"
    assert_schema_conform(200)
    response.parsed_body.fetch("edition")
  end

  it "GET は、組み終えた最新の紙面を、その日付とともに返すこと" do
    [date - 2, date - 1].each { |issued_on| Edition.create!(issued_on:, status: :published) }
    latest = Edition.create!(issued_on: date, status: :composing)

    %w[composing not_configured failed].each do |status|
      latest.update!(status:)
      expect(get_edition).to eq("issued_on" => "2026-01-01", "topics" => [])
    end
    latest.published!
    expect(get_edition).to include("issued_on" => "2026-01-02")
  end

  it "GET は、組み終えた紙面がまだなければ、null を返すこと" do
    Edition.create!(issued_on: date, status: :failed)

    expect(get_edition).to be_nil
  end

  it "GET は、載せた記事だけを、話題の順、代表の記事の順に返すこと" do
    articles = Array.new(5) { create_article(source) }
    edition = Edition.create!(issued_on: date, status: :published)
    brief = edition.topics.create!(section: "brief", position: 2, headline: "短信")
    front = edition.topics.create!(section: "front", position: 1, headline: "一面", summary: "要約", reason: "理由")
    [[front, 2], [front, 1], [brief, 1], [nil, nil]].each_with_index do |(edition_topic, position), index|
      edition.edition_articles.create!(article: articles[index], edition_topic:, position:)
    end
    edition.edition_articles.create!(article: articles[4], omitted: true)

    expect(get_edition["topics"].map { |topic| [topic["headline"], topic["articles"].pluck("id")] })
      .to eq([["一面", [articles[1].id, articles[0].id]], ["短信", [articles[2].id]]])
  end

  it "GET は、載せた記事が情報源と一緒に消えた話題を返さないこと" do
    edition = Edition.create!(issued_on: date, status: :published)
    edition_topic = edition.topics.create!(section: "main", position: 1, headline: "見出し")
    edition.edition_articles.create!(article: create_article(source), edition_topic:, position: 1)
    Source::Remover.call(source)

    expect(get_edition["topics"]).to eq([])
  end
end
