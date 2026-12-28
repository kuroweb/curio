RSpec.describe Article::SocialCount::Writer do
  let(:now) { Time.utc(2026, 6, 1) }

  before { travel_to(now) }

  def write(article, counts = {}, counted_at: now)
    described_class.call(article, counts, counted_at:)
    article.social_counts.order(:kind)
           .map { |row| row.slice(:kind, :count, :counted_at, :next_fetch_at).symbolize_keys }
  end

  it "情報源の応答にあった数を種類ごとに残し、次の応答の数で書き換えること" do
    article = create_article
    write(article, { "hatena_bookmark" => 3, "hacker_news_point" => 100 }, counted_at: now - 1.hour)

    expect(write(article, { "hatena_bookmark" => 5 })).to eq(
      [{ kind: "hacker_news_point", count: 100, counted_at: now - 1.hour, next_fetch_at: nil },
       { kind: "hatena_bookmark", count: 5, counted_at: now, next_fetch_at: nil }]
    )
  end

  {
    "https://zenn.dev/user/articles/a-b_c1" => %w[zenn_like],
    "https://zenn.dev/user/articles/abc?locale=en" => %w[zenn_like],
    "https://qiita.com/user/items/0123456789abcdef0123" => %w[qiita_like],
    "https://zenn.dev/user/scraps/abc" => [], "https://zenn.dev/user/books/abc" => [],
    "https://zenn.dev/topics/rails" => [],
    "https://qiita.com/official-columns/event/202612" => [],
    "https://qiita.com/user/private/0123456789abcdef0123" => [],
    "https://example.com/?u=https://zenn.dev/user/articles/abc" => [], nil => []
  }.each do |normalized_url, kinds|
    it "#{normalized_url.inspect} の記事に、#{kinds} の数を取りに行く予定を入れること" do
      expect(write(create_article(normalized_url:)))
        .to eq(kinds.map { |kind| { kind:, count: nil, counted_at: nil, next_fetch_at: now } })
    end
  end

  it "取った数と次の予定を、情報源の取得のたびに変えないこと" do
    article = create_article(normalized_url: "https://zenn.dev/user/articles/abc")
    write(article)
    article.social_counts.sole.update!(count: 7, counted_at: now, next_fetch_at: now + 1.day)

    expect(write(article).sole).to include(count: 7, next_fetch_at: now + 1.day)
  end

  it "見つけてから7日を過ぎた記事には、予定を入れないこと" do
    article = create_article(normalized_url: "https://zenn.dev/user/articles/abc", first_seen_at: now - 8.days)

    expect(write(article)).to be_empty
  end
end
