RSpec.describe TrialFetch::Runner do
  let(:trial_fetch) { TrialFetch.create!(url: "https://example.com/feed.xml") }

  before do
    stub_resolver
    stub_proxies
  end

  it "件数と先頭20件の題名を残し、情報源と記事は保存しないこと" do
    stub_request(:get, trial_fetch.url).to_return(body: rss(*(1..21).map { |i| rss_item(i) }))

    described_class.call(trial_fetch)

    expect(trial_fetch.reload).to have_attributes(item_count: 21, titles: (1..20).map { |i|
      "記事#{i}"
    }, error: nil, finished_at: be_present)
    expect([Source, Article, Entry, FetchResult].map(&:count)).to all(be_zero)
  end

  it "Hacker News の投稿を読み取ること" do
    trial_fetch.update!(fetch_method: "hacker_news")
    stub_request(:get, trial_fetch.url).to_return(body: hacker_news(hacker_news_hit(1), hacker_news_hit(2)))

    described_class.call(trial_fetch)

    expect(trial_fetch.reload).to have_attributes(item_count: 2, titles: %w[投稿1 投稿2], error: nil)
  end

  it "Web ページから、セレクターに当てはまるリンクを読み取ること" do
    trial_fetch.update!(fetch_method: "html", link_selector: "li a")
    page = { body: '<a href="/">トップ</a><li><a href="/1">記事1</a></li>', headers: { "Content-Type" => "text/html" } }
    stub_request(:get, trial_fetch.url).with(headers: { "Accept" => %r{\Atext/html} }).to_return(page)

    described_class.call(trial_fetch)

    expect(trial_fetch.reload).to have_attributes(item_count: 1, titles: %w[記事1], error: nil)
  end

  it "失敗したら理由を残すこと" do
    stub_request(:get, trial_fetch.url).to_return(status: 404)

    described_class.call(trial_fetch)

    expect(trial_fetch.reload).to have_attributes(item_count: nil, error: "相手サイトがエラーを返しました（HTTP 404）",
                                                  finished_at: be_present)
  end
end
