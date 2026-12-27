RSpec.describe Article::Edition::CandidateSelector do
  let(:source) { create_source }
  let(:edition) { Edition.create!(issued_on: Date.new(2026, 1, 10), status: :composing) }

  before { travel_to(Time.utc(2026, 1, 9, 21)) }

  def add_previous_edition(day, status: :published)
    Edition.create!(issued_on: Date.new(2026, 1, day), status:)
  end

  def select_from_each_day
    articles = (4..9).index_with { |day| create_article(source, published_at: Time.utc(2026, 1, day)) }
    selected = described_class.call(edition).articles
    articles.select { |_, article| selected.include?(article) }.keys
  end

  it "前の紙面の日付の0時（日本時間）からの記事のうち、まだ候補にしていないものを、既読も含めて古い順に選ぶこと" do
    midnight = Time.utc(2026, 1, 8, 15)
    newer = create_article(source, published_at: 1.hour.ago, read_at: Time.current)
    oldest = create_article(source, published_at: midnight)
    create_article(source, published_at: midnight - 1.second)
    used = create_article(source, published_at: 1.hour.ago)
    add_previous_edition(9).edition_articles.create!(article: used)

    expect(described_class.call(edition)).to have_attributes(articles: [oldest, newer], omitted_ids: [])
  end

  it "紙面がまだ1つもなければ、前の日の記事から選ぶこと" do
    expect(select_from_each_day).to eq([9])
  end

  it "紙面を組めなかった日があれば、最後に組めた紙面の日付の記事から選ぶこと" do
    add_previous_edition(8)
    add_previous_edition(9, status: :failed)

    expect(select_from_each_day).to eq([8, 9])
  end

  it "紙面を組めない日が続いても、3日より前の記事は選ばないこと" do
    add_previous_edition(5)

    expect(select_from_each_day).to eq([7, 8, 9])
  end

  it "公開日時のない記事は、初めて見た日時で比べること" do
    create_article(source, first_seen_at: 3.days.ago)
    create_article(source, first_seen_at: 2.days.ago)
    found_yesterday = create_article(source, first_seen_at: 2.hours.ago)

    expect(described_class.call(edition).articles).to eq([found_yesterday])
  end

  it "公開日時のない記事のうち、情報源の初めての取得で見つけたものは選ばないこと" do
    first_fetched_at = 2.hours.ago
    2.times { create_article(source, first_seen_at: first_fetched_at) }
    found_later = create_article(source, first_seen_at: 1.hour.ago)

    expect(described_class.call(edition).articles).to eq([found_later])
  end

  it "新しく登録した情報源の、前の日より古い記事は選ばないこと" do
    create_article(source, published_at: 3.days.ago, first_seen_at: 1.hour.ago)

    expect(described_class.call(edition).articles).to eq([])
  end

  it "ほかの情報源で前の日より古いと分かる記事は、選ばないこと" do
    article = create_article(source, create_source(url: "https://example.org/feed"), published_at: 1.hour.ago)
    article.entries.first.update!(published_at: 3.days.ago)

    expect(described_class.call(edition).articles).to eq([])
  end

  it "多すぎるときは、情報源ごとに新しいものから順番に取り、残りを別に返すこと" do
    stub_const("#{described_class}::SIZE", 3)
    quiet = create_source(url: "https://example.org/feed")
    busy_articles = [1, 2, 3].map { |hours| create_article(source, published_at: hours.hours.ago) }
    quiet_article = create_article(quiet, published_at: 5.hours.ago)

    selection = described_class.call(edition)

    expect(selection.articles).to eq([quiet_article, busy_articles[1], busy_articles[0]])
    expect(selection.omitted_ids).to eq([busy_articles[2].id])
  end

  it "複数の情報源に載った記事を、1回だけ選ぶこと" do
    article = create_article(source, create_source(url: "https://example.org/feed"), published_at: 1.hour.ago)

    expect(described_class.call(edition).articles).to eq([article])
  end
end
