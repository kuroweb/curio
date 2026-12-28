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
    [{ fetch_method: "xml" }, /取得方法/],
    [{ link_selector: "a" }, /Web ページでだけ/],
    [{ min_points: 100 }, /Hacker News でだけ/],
    [{ search_attribute: "url" }, /Hacker News でだけ/],
    [{ read_article_pages: nil }, /記事のページ/],
    [{ trending: nil }, /トレンド/]
  ].each do |attributes, message|
    it "#{attributes.inspect.truncate(60)} は登録しないこと" do
      valid = { name: "a", url: "https://example.com" }

      expect { described_class.call(Source.new, valid.merge(attributes)) }.to raise_error(ArgumentError, message)
    end
  end

  it "RSS の情報源では、検索語の null は何も変えず、値は受け付けないこと" do
    source = create_source(fetched)

    expect { described_class.call(source, search_query: nil) }.not_to(change { source.reload.attributes })
    expect { described_class.call(source, search_query: "ruby") }.to raise_error(ArgumentError, /Hacker News でだけ/)
  end

  context "Hacker News の情報源のとき" do
    def create_hacker_news(attributes = {})
      described_class.call(Source.new, { name: "HN", fetch_method: "hacker_news", min_points: 100 }.merge(attributes))
    end

    it "記事のページを読む設定で登録し、指定すれば読まないこと" do
      expect(create_hacker_news).to have_attributes(fetch_method: "hacker_news", search_query: nil, min_points: 100,
                                                    read_article_pages: true)
      expect(create_hacker_news(min_points: 200, read_article_pages: false).read_article_pages).to be(false)
    end

    it "条件の一部を変えると、残りの条件を保ち、取得の状況を消してすぐに取得すること" do
      source = create_hacker_news(search_query: "ruby", search_attribute: "url")
      old_url = source.url
      source.update!(fetched)

      described_class.call(source, min_points: 50)

      expect(source.reload).to have_attributes(search_query: "ruby", search_attribute: "url", min_points: 50,
                                               next_fetch_at: now, content_digest: nil, item_count: nil)
      expect(source.url).to eq(old_url.sub("100&query", "50&query"))
    end

    it "条件のほかを変えても、取得の状況を残すこと" do
      source = create_hacker_news(search_query: "ruby")
      source.update!(fetched)

      described_class.call(source, name: "新しい名前", enabled: false)

      expect(source.reload).to have_attributes(name: "新しい名前", search_query: "ruby", content_digest: "b")
    end

    it "取得方法と URL は変えられないこと" do
      source = create_hacker_news

      expect { described_class.call(source, fetch_method: "rss") }.to raise_error(ArgumentError, /取得方法は変えられません/)
      expect { described_class.call(source, url: "https://example.com") }.to raise_error(ArgumentError, /URL を指定できません/)
    end
  end

  it "Web ページのセレクターだけを変えると、URL を保ち、取得の状況を消してすぐに取得すること" do
    source = described_class.call(Source.new, name: "a", fetch_method: "html", url: "https://example.com/news",
                                              link_selector: "main a")
    expect(source.read_article_pages).to be(true)
    source.update!(fetched)

    described_class.call(source, link_selector: "main h3 a")

    expect(source.reload).to have_attributes(url: "https://example.com/news", link_selector: "main h3 a",
                                             next_fetch_at: now, content_digest: nil, etag: nil)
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

  it "間隔を変えたとき、最後の成功のあとの朝5時（日本時間）までに取得する予定にすること" do
    source = create_source(fetched.merge(fetch_interval_minutes: 60))

    described_class.call(source, fetch_interval_minutes: 1440)

    expect(source.reload.next_fetch_at).to eq(Time.utc(2026, 1, 1, 20))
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
