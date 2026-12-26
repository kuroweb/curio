RSpec.describe Source::Writer do
  let(:now) { Time.utc(2026, 1, 1) }
  let(:fetched) do
    { last_succeeded_at: now - 1.hour, next_fetch_at: now + 23.hours, etag: "a", content_digest: "b", item_count: 3 }
  end

  before { travel_to(now) }

  it "すぐに取得する予定で登録すること" do
    source = described_class.call(Source.new, name: " Ruby ", url: " https://example.com/feed#top ")

    expect(source).to have_attributes(name: "Ruby", url: "https://example.com/feed", fetch_interval_minutes: nil,
                                      enabled: true, next_fetch_at: now)
  end

  [
    [{ name: "" }, /名前を入力/],
    [{ name: "a" * 101 }, /100文字以内/],
    [{ url: "" }, /URL を入力/],
    [{ url: "ftp://example.com" }, %r{http:// か https://}],
    [{ url: "https:///feed" }, %r{http:// か https://}],
    [{ url: "https://user:pass@example.com" }, /パスワード/],
    [{ url: "https://exa mple.com" }, /正しくありません/],
    [{ url: "https://example.com/#{'a' * 2000}" }, /2000文字以内/],
    [{ fetch_interval_minutes: 29 }, /30分から24時間/],
    [{ fetch_interval_minutes: 1441 }, /30分から24時間/],
    [{ enabled: nil }, /休止/],
    [{ read_article_pages: nil }, /記事のページ/]
  ].each do |attributes, message|
    it "#{attributes.inspect.truncate(60)} は登録しないこと" do
      valid = { name: "a", url: "https://example.com" }

      expect { described_class.call(Source.new, valid.merge(attributes)) }.to raise_error(ArgumentError, message)
    end
  end

  it "URL を変えたら、取得の状況を消してすぐに取得すること" do
    source = create_source(fetched)

    described_class.call(source, url: "https://example.org/feed")

    expect(source.reload).to have_attributes(next_fetch_at: now, last_succeeded_at: nil, etag: nil,
                                             content_digest: nil, item_count: nil)
  end

  it "間隔を変えたら、最後の成功から数えて次回時刻を決め直すこと" do
    source = create_source(fetched)

    described_class.call(source, fetch_interval_minutes: 120)

    expect(source.reload).to have_attributes(next_fetch_at: now + 1.hour, etag: "a")
  end

  it "失敗が続いている間は、間隔を変えても次回時刻を早めないこと" do
    source = create_source(fetched.merge(failure_count: 2))

    described_class.call(source, fetch_interval_minutes: 30)

    expect(source.reload.next_fetch_at).to eq(now + 23.hours)
  end

  it "休止しても、記事と取得の状況を残すこと" do
    source = create_source(fetched)
    source.entries.create!(article: Article.create!(title: "a", first_seen_at: now), identifier: "1", title: "a",
                           first_seen_at: now)

    described_class.call(source, enabled: false)

    expect(source.reload).to have_attributes(enabled: false, item_count: 3, last_succeeded_at: now - 1.hour)
    expect(source.entries.count).to eq(1)
  end
end
