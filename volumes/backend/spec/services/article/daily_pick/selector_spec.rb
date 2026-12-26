RSpec.describe Article::DailyPick::Selector do
  let(:busy) { create_source(url: "https://example.com/busy") }
  let(:quiet) { create_source(url: "https://example.com/quiet") }

  before { freeze_time }

  def article(*sources, hours_ago:)
    create_article(*sources, published_at: hours_ago.hours.ago)
  end

  it "情報源ごとに順番に取り、同じ順番の中では新しい順にすること" do
    busy_articles = [1, 2, 3].map { |hours_ago| article(busy, hours_ago:) }
    quiet_articles = [10, 20].map { |hours_ago| article(quiet, hours_ago:) }

    expect(described_class.call(DailyPick.today, 4)).to eq(
      [busy_articles[0], quiet_articles[0], busy_articles[1], quiet_articles[1]].map(&:id)
    )
  end

  it "今日すでに選んだ件数の少ない情報源を先にすること" do
    [1, 2].each.with_index(1) do |hours_ago, position|
      DailyPick.create!(picked_on: DailyPick.today, article: article(busy, hours_ago:), position:)
    end
    article(busy, hours_ago: 3)
    quiet_articles = [10, 20].map { |hours_ago| article(quiet, hours_ago:) }

    expect(described_class.call(DailyPick.today, 2)).to eq(quiet_articles.map(&:id))
  end

  it "公開から7日以内の記事だけを選び、公開日がないか未来の記事は、初めて見た日時から数えること" do
    recent = [
      create_article(busy, published_at: 7.days.ago, first_seen_at: Time.current),
      create_article(busy, published_at: nil, first_seen_at: 7.days.ago),
      create_article(busy, published_at: 1.year.from_now, first_seen_at: 7.days.ago)
    ]
    create_article(busy, published_at: 7.days.ago - 1.second, first_seen_at: Time.current)
    create_article(busy, published_at: nil, first_seen_at: 7.days.ago - 1.second)
    create_article(busy, published_at: 1.year.from_now, first_seen_at: 7.days.ago - 1.second)

    expect(described_class.call(DailyPick.today, 20)).to match_array(recent.map(&:id))
  end

  it "複数の情報源に載った記事を、1回だけ選ぶこと" do
    shared = article(busy, quiet, hours_ago: 1)
    own = article(busy, hours_ago: 2)

    expect(described_class.call(DailyPick.today, 5)).to eq([shared.id, own.id])
  end
end
