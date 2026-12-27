RSpec.describe Article::Search::EditionArchive do
  let(:date) { Date.new(2026, 1, 2) }
  let(:source) { create_source }

  def create_edition(issued_on, *headlines, status: :published)
    Edition.create!(issued_on:, status:).tap do |edition|
      headlines.each.with_index(1) do |headline, position|
        edition_topic = edition.topics.create!(section: "main", position:, headline:)
        edition.edition_articles.create!(article: create_article(source), edition_topic:, position: 1)
      end
    end
  end

  def headlines_of(editions)
    editions.map { |edition| [edition.issued_on, edition.topics.map(&:headline)] }
  end

  it "組み終えた紙面だけを、日付の新しい順に、話題の見出しとともに返すこと" do
    create_edition(date - 3, "古い日")
    create_edition(date, "先頭", "2番目")
    create_edition(date - 1)
    create_edition(date - 2, status: :failed)

    editions = described_class.call.editions

    expect(headlines_of(editions)).to eq([[date, %w[先頭 2番目]], [date - 1, []], [date - 3, %w[古い日]]])
    expect(editions[1].lead_article).to be_nil
  end

  it "話題を、紙面の順に先頭から5件だけ返すこと" do
    edition = create_edition(date, *("2".."6"))
    edition.topics.reverse_each { |topic| topic.update!(position: topic.position + 1) }
    first = edition.topics.create!(section: "front", position: 1, headline: "1")
    edition.edition_articles.create!(article: create_article(source), edition_topic: first, position: 1)

    expect(headlines_of(described_class.call.editions)).to eq([[date, %w[1 2 3 4 5]]])
  end

  it "先頭の話題の、代表の記事を返すこと" do
    edition = create_edition(date, "先頭", "2番目")
    lead_topic = edition.topics.first
    lead_topic.edition_articles.sole.update!(position: 2)
    lead_article = create_article(source)
    edition.edition_articles.create!(article: lead_article, edition_topic: lead_topic, position: 1)

    expect(described_class.call.editions.sole.lead_article).to eq(lead_article)
  end

  it "代表の記事が情報源と一緒に消えたら、同じ話題に残った先頭の記事を返すこと" do
    edition = create_edition(date, "先頭")
    article = create_article(create_source(url: "https://example.org/feed"))
    edition.edition_articles.create!(article:, edition_topic: edition.topics.sole, position: 2)

    Source::Remover.call(source)

    expect(described_class.call.editions.sole.lead_article).to eq(article)
  end

  it "先頭の話題の記事が情報源と一緒に消えたら、残った話題を先頭として返すこと" do
    edition = create_edition(date, "消える")
    edition_topic = edition.topics.create!(section: "main", position: 2, headline: "残る")
    article = create_article(create_source(url: "https://example.org/feed"))
    edition.edition_articles.create!(article:, edition_topic:, position: 1)

    Source::Remover.call(source)

    editions = described_class.call.editions
    expect(headlines_of(editions)).to eq([[date, %w[残る]]])
    expect(editions.sole.lead_article).to eq(article)
  end

  it "続きを抜けも重なりもなく返し、最後のページでは続きがないとすること" do
    stub_const("#{described_class}::PAGE_SIZE", 2)
    4.times { |days| create_edition(date - days) }

    first = described_class.call
    second = described_class.call(cursor: first.next_cursor)

    expect((first.editions + second.editions).map(&:issued_on)).to eq([date, date - 1, date - 2, date - 3])
    expect(second.next_cursor).to be_nil
  end
end
