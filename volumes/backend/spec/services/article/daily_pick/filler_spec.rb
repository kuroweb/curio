RSpec.describe Article::DailyPick::Filler do
  let(:source) { create_source }
  let(:now) { Time.utc(2026, 1, 1, 3) }

  before { travel_to(now) }

  def create_articles(count, *sources, **attributes)
    Array.new(count) { |index| create_article(*sources, published_at: now - index.hours, **attributes) }
  end

  def picked_articles(date = DailyPick.today)
    DailyPick.where(picked_on: date).order(:position).map(&:article)
  end

  it "未読の記事を、新しい順に20件まで選ぶこと" do
    articles = create_articles(22, source)
    articles.first.update!(read_at: now)

    described_class.call

    expect(picked_articles).to eq(articles[1..20])
    expect(DailyPick.order(:position).pluck(:position)).to eq((1..20).to_a)
  end

  it "2回動いても、選んだ記事を読んでも、入れ替えないこと" do
    articles = create_articles(21, source)
    described_class.call
    articles.first.update!(read_at: now)

    expect { described_class.call }.not_to(change { picked_articles.map(&:id) })
  end

  it "20件に満たない間は、新しく届いた記事を後ろに足すこと" do
    old = create_articles(2, source)
    described_class.call
    added = create_article(source, published_at: now + 1.minute)

    2.times { described_class.call }

    expect(picked_articles).to eq([*old, added])
  end

  it "日本時間で日付が変わったら、残っている未読から新しい日の分を選ぶこと" do
    articles = create_articles(2, source)
    described_class.call
    articles.first.update!(read_at: now)

    travel_to(Time.utc(2026, 1, 1, 14, 59))
    expect { described_class.call }.not_to change(DailyPick, :count)

    travel_to(Time.utc(2026, 1, 1, 15, 0))
    described_class.call
    expect(picked_articles(Date.new(2026, 1, 2))).to eq([articles.last])
    expect(picked_articles(Date.new(2026, 1, 1))).to eq(articles)
  end

  it "選んだ記事が消えたら、空いた順番に足すこと" do
    other = create_source(url: "https://example.org")
    create_article(other, published_at: now + 1.hour)
    kept = create_articles(21, source)
    described_class.call
    Source::Remover.call(other)

    described_class.call

    expect(picked_articles).to match_array(kept.first(20))
  end

  it "選ぶ処理が重なっても、20件を超えないこと" do
    articles = create_articles(40, source)
    allow(Article::DailyPick::Selector).to receive(:call).and_wrap_original do |_, date, limit|
      articles.last(20).each.with_index(1) do |article, position|
        DailyPick.create!(picked_on: date, article:, position:)
      end
      articles.first(limit).map(&:id)
    end

    described_class.call

    expect(picked_articles).to eq(articles.last(20))
  end
end
