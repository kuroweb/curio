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

  it "組み終えた紙面だけを、日付の新しい順に、先頭の話題の見出しとともに返すこと" do
    create_edition(date - 3, "古い日")
    create_edition(date, "先頭", "2番目")
    create_edition(date - 1)
    create_edition(date - 2, status: :failed)

    expect(described_class.call.editions.map(&:to_h))
      .to eq([{ issued_on: date, headline: "先頭" }, { issued_on: date - 1, headline: nil },
              { issued_on: date - 3, headline: "古い日" }])
  end

  it "先頭の話題の記事が情報源と一緒に消えたら、残った話題の見出しを返すこと" do
    edition = create_edition(date, "消える")
    edition_topic = edition.topics.create!(section: "main", position: 2, headline: "残る")
    article = create_article(create_source(url: "https://example.org/feed"))
    edition.edition_articles.create!(article:, edition_topic:, position: 1)

    Source::Remover.call(source)

    expect(described_class.call.editions.sole.headline).to eq("残る")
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
