RSpec.describe Source::Crawling::Interval do
  let(:now) { Time.utc(2026, 5, 31, 20) }

  before { travel_to(now) }

  def add_entries(source, *published_times)
    published_times.each_with_index do |published_at, index|
      article = Article.create!(title: "a", first_seen_at: now)
      source.entries.create!(article:, identifier: index.to_s, title: "a", published_at:, first_seen_at: now)
    end
  end

  it "固定した間隔をそのまま使うこと" do
    expect(described_class.call(create_source(fetch_interval_minutes: 45))).to eq(45.minutes)
  end

  it "自動では、最近の投稿の平均間隔の半分にすること" do
    source = create_source
    add_entries(source, *(1..5).map { |i| now - (i * 8).hours })

    expect(described_class.call(source)).to eq(4.hours)
  end

  it "自動では、30分から24時間の間に収めること" do
    frequent = create_source
    rare = create_source(url: "https://example.org/feed")
    add_entries(frequent, *(1..10).map { |i| now - i.minutes })
    add_entries(rare, now - 1.year)

    expect(described_class.call(frequent)).to eq(30.minutes)
    expect(described_class.call(rare)).to eq(24.hours)
  end

  it "まだ記事がなければ、30分にすること" do
    expect(described_class.call(create_source)).to eq(30.minutes)
  end

  it "未来の公開日は、初めて見た日時として扱うこと" do
    source = create_source
    add_entries(source, now + 1.year)

    expect(described_class.call(source)).to eq(30.minutes)
  end

  it "朝5時（日本時間）をまたぐ間隔は、朝5時までに縮めること" do
    daily = create_source(fetch_interval_minutes: 1440)
    frequent = create_source(url: "https://example.org/feed", fetch_interval_minutes: 60)
    travel_to(now - 2.hours)

    expect(described_class.call(daily)).to eq(2.hours)
    expect(described_class.call(frequent)).to eq(1.hour)
  end

  it "1秒未満の端数があっても、朝5時より前にしないこと" do
    from = now - 2.hours + 0.123456r

    expect(from + described_class.call(create_source(fetch_interval_minutes: 1440), from:)).to be >= now
  end

  it "朝5時の直前でも、30分は空けること" do
    travel_to(now - 10.minutes)

    expect(described_class.call(create_source(fetch_interval_minutes: 1440))).to eq(30.minutes)
  end

  context "トレンドの情報源のとき" do
    let(:source) { create_source(fetch_interval_minutes: 1440, trending: true) }

    it "朝5時20分（日本時間）をまたぐ間隔は、朝5時20分までに縮めること" do
      expect(described_class.call(source, from: now - 2.hours)).to eq(140.minutes)
      expect(described_class.call(source, from: now - 10.minutes)).to eq(30.minutes)
      expect(described_class.call(source, from: now + 20.minutes)).to eq(24.hours)
    end

    it "朝5時20分の直前でも、30分は空けること" do
      expect(described_class.call(source, from: now + 10.minutes)).to eq(30.minutes)
    end

    it "次の予定が朝5時20分の直前30分に入るときは、朝5時20分まで遅らせること" do
      source.fetch_interval_minutes = 180
      before_window = Time.utc(2026, 5, 31, 16, 49, 59)

      expect(described_class.call(source, from: before_window)).to eq(3.hours)
      expect(described_class.call(source, from: before_window + 1.second)).to eq(210.minutes)
      expect(described_class.call(source, from: before_window + 30.minutes)).to eq(3.hours + 1.second)
    end

    it "失敗が続いている間は、朝5時20分に合わせて縮めず、遅らせないこと" do
      source.failure_count = 1
      expect(described_class.call(source, from: now - 2.hours)).to eq(24.hours)

      source.fetch_interval_minutes = 180
      expect(described_class.call(source, from: now - 3.hours)).to eq(3.hours)
    end
  end

  it "トレンドでない情報源は、次の予定が朝5時の直前30分に入っても遅らせないこと" do
    source = create_source(fetch_interval_minutes: 180)

    expect(described_class.call(source, from: now - 190.minutes)).to eq(3.hours)
  end

  it "失敗が続いている間は、朝5時に合わせて縮めないこと" do
    travel_to(now - 2.hours)

    expect(described_class.call(create_source(fetch_interval_minutes: 1440, failure_count: 1))).to eq(24.hours)
  end

  it "失敗が続くと間隔を倍に延ばし、7日で止めること" do
    intervals = [1, 2, 3, 20].map { |count| described_class.call(create_source(url: "https://example.com/#{count}", fetch_interval_minutes: 60, failure_count: count)) }

    expect(intervals).to eq([1.hour, 2.hours, 4.hours, 7.days])
  end
end
