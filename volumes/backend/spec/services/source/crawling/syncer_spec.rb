RSpec.describe Source::Crawling::Syncer do
  let(:now) { Time.utc(2026, 6, 1, 12) }
  let(:source) { create_source(fetch_interval_minutes: 60, fetch_queued_at: now) }
  let(:url) { source.url }

  before do
    stub_resolver
    stub_proxies
    travel_to(now)
  end

  def sync
    open_sites
    described_class.call(source)
    source.reload
  end

  it "記事、応答、履歴を保存し、次回時刻を決めること" do
    stub_request(:get, url).to_return(body: rss(rss_item(1), rss_item(2)), headers: { "ETag" => '"v1"' })

    sync

    expect(source).to have_attributes(
      last_succeeded_at: now, next_fetch_at: now + 1.hour, fetch_queued_at: nil, etag: '"v1"',
      item_count: 2, new_item_count: 2, all_items_new: false, failure_count: 0, last_error: nil
    )
    expect(Article.order(:id).map { |article| [article.title, article.content.body] }).to eq([%w[記事1 本文1], %w[記事2 本文2]])
    expect(source.fetch_results.sole).to have_attributes(url:, headers: { "etag" => '"v1"' })
    expect(source.fetch_histories.sole).to have_attributes(result: "changed", item_count: 2, new_item_count: 2)
  end

  it "新しい記事があったときだけ、記事のページかサムネイルを続けて取れていないかを確かめること" do
    allow(Article::Crawling::FailureReporter).to receive(:call)
    stub_request(:get, url).to_return(body: rss(rss_item(1)))

    2.times { sync }

    expect(Article::Crawling::FailureReporter).to have_received(:call).once.with(source)
  end

  it "同じ応答で2回動いても、記事と応答が増えないこと" do
    stub_request(:get, url).to_return(body: rss(rss_item(1)))

    sync
    source.update!(content_digest: nil)

    expect { sync }.not_to(change do
      [Article.count, Entry.count, ArticleContent.count, FetchResult.count, Entry.sole.updated_at]
    end)
    expect(source.new_item_count).to eq(0)
  end

  it "304 なら解析せず、成功として記録すること" do
    stub_request(:get, url).to_return({ body: rss(rss_item(1)), headers: { "ETag" => '"v1"' } }, { status: 304 })
    sync
    allow(Source::Crawling::RssParser).to receive(:call)

    travel_to(now + 1.hour)
    sync

    expect(Source::Crawling::RssParser).not_to have_received(:call)
    expect(source).to have_attributes(last_succeeded_at: now + 1.hour, item_count: 1, new_item_count: 0, etag: '"v1"')
    expect(source.fetch_histories.last.result).to eq("unchanged")
  end

  it "ETag のない相手でも、本文のハッシュが同じなら解析しないこと" do
    stub_request(:get, url).to_return(body: rss(rss_item(1)))
    sync
    allow(Source::Crawling::RssParser).to receive(:call)

    sync

    expect(Source::Crawling::RssParser).not_to have_received(:call)
    expect(source.fetch_histories.last.result).to eq("unchanged")
  end

  it "Hacker News の投稿を、同じ URL の RSS の記事と束ねること" do
    stub_request(:get, url).to_return(body: rss(rss_item(1)))
    sync
    hacker_news_source = create_source(fetch_method: "hacker_news", url: "https://example.org/search", min_points: 1)
    stub_request(:get, hacker_news_source.url)
      .to_return(body: hacker_news(hacker_news_hit(1, story_text: "紹介"), hacker_news_hit(2)))

    open_sites
    described_class.call(hacker_news_source)

    expect(hacker_news_source.reload).to have_attributes(item_count: 2, new_item_count: 2, last_error: nil)
    expect(Article.count).to eq(2)
    expect(source.entries.sole.article).to have_attributes(entries: have_attributes(size: 2),
                                                           content: have_attributes(body: "本文1"))
  end

  it "取得している間にセレクターが変えられたら、前のセレクターで見つけた記事を保存しないこと" do
    html_source = create_source(fetch_method: "html", url: "https://example.org/news", link_selector: "a")
    stub_request(:get, html_source.url).to_return do
      Source.find(html_source.id).update!(link_selector: "li a")
      { body: '<a href="/1">記事1</a>', headers: { "Content-Type" => "text/html" } }
    end

    described_class.call(html_source)

    expect(html_source.entries.count).to eq(0)
  end

  it "RSS は RSS を、Web ページは HTML を優先して求めること" do
    html_source = create_source(fetch_method: "html", url: "https://example.org/news", link_selector: "a")
    stub_request(:get, url).with(headers: { "Accept" => %r{\Aapplication/rss\+xml} }).to_return(body: rss(rss_item(1)))
    page = { body: '<a href="/1">記事1</a>', headers: { "Content-Type" => "text/html" } }
    stub_request(:get, html_source.url).with(headers: { "Accept" => %r{\Atext/html} }).to_return(page)

    sync
    described_class.call(html_source)

    expect([source, html_source.reload]).to all(have_attributes(last_error: nil, item_count: 1))
  end

  it "2回目からの取得が全件新着なら、取りこぼしの疑いを記録すること" do
    stub_request(:get, url).to_return({ body: rss(rss_item(1)) }, { body: rss(rss_item(2), rss_item(3)) },
                                      { body: rss(rss_item(3), rss_item(4)) })

    sync
    expect(sync.all_items_new).to be(true)
    expect(source.fetch_histories.last.all_items_new).to be(true)
    expect(sync.all_items_new).to be(false)
  end

  context "除外するサイトがあるとき" do
    let(:excluded_item) { rss_item(9, link: "https://www.nytimes.com/9") }

    before { ExcludedSite.create!(domain: "nytimes.com") }

    it "そのサイトの記事を保存せず、読み取れた件数にだけ数えること" do
      stub_request(:get, url).to_return(body: rss(excluded_item, rss_item(1)))

      expect(sync).to have_attributes(item_count: 2, new_item_count: 1, last_error: nil)
      expect(Entry.sole.identifier).to eq("guid:id-1")
    end

    it "除外していない掲載だけで、全件新着かを決めること" do
      stub_request(:get, url).to_return({ body: rss(rss_item(1)) }, { body: rss(excluded_item, rss_item(2)) },
                                        { body: rss(excluded_item, rss_item(2), rss_item(3)) })

      expect(Array.new(3) { sync.all_items_new }).to eq([false, true, false])
    end

    it "掲載がすべて除外したサイトのものでも、0件の失敗にも、全件新着にもしないこと" do
      responses = (1..4).map { |n| { body: rss(rss_item(n, link: "https://nytimes.com/#{n}")) } }
      stub_request(:get, url).to_return(*responses)

      expect(Array.new(4) { sync.slice(:item_count, :new_item_count, :all_items_new, :failure_count).values })
        .to all(eq([1, 0, false, 0]))
    end

    it "除外を外すと、応答が変わっていなくても、次の取得で取り込むこと" do
      stub_request(:get, url).to_return(body: rss(excluded_item, rss_item(1)), headers: { "ETag" => '"v1"' })
      sync

      ExcludedSite::Remover.call(ExcludedSite.sole)
      source.reload

      expect(sync).to have_attributes(new_item_count: 1, all_items_new: false)
      expect(Article.pluck(:title)).to contain_exactly("記事1", "記事9")
    end

    it "取得している間に除外を外しても、応答が変わっていなければ、その次の取得で取り込むこと" do
      response = { body: rss(excluded_item, rss_item(1)), headers: { "ETag" => '"v1"' } }
      restore = lambda do |_request|
        ExcludedSite.find_each { |excluded_site| ExcludedSite::Remover.call(excluded_site) }
        response
      end
      stub_request(:get, url).to_return(response, restore, response)

      expect(Array.new(2) { sync.slice(:new_item_count, :etag, :content_digest).values }.last).to eq([0, nil, nil])
      expect(sync.new_item_count).to eq(1)
      expect(Article.pluck(:title)).to contain_exactly("記事1", "記事9")
    end
  end

  it "失敗が続くと次回時刻を延ばし、成功したら元に戻すこと" do
    stub_request(:get, url).to_return({ status: 500 }, { status: 500 }, { body: rss(rss_item(1)) })

    expect(sync).to have_attributes(failure_count: 1, next_fetch_at: now + 1.hour, last_error: /HTTP 500/,
                                    last_succeeded_at: nil, fetch_queued_at: nil)
    expect(sync).to have_attributes(failure_count: 2, next_fetch_at: now + 2.hours)
    expect(source.fetch_histories.pluck(:result)).to eq(%w[failed failed])
    expect(sync).to have_attributes(failure_count: 0, next_fetch_at: now + 1.hour, last_error: nil)
  end

  it "プロキシの失敗は、連続で失敗した回数を変えず、10分後に取り直すこと" do
    source.update!(failure_count: 6)
    allow(Source::Crawling::Proxy::List.instance).to receive(:sample)
      .and_raise(Source::Crawling::ProxyError, "プロキシが未設定です")

    2.times do
      expect(sync).to have_attributes(failure_count: 6, next_fetch_at: now + 10.minutes, fetch_queued_at: nil,
                                      last_error: "プロキシが未設定です")
    end
    expect(source.fetch_histories.pluck(:result, :error)).to eq([%w[failed プロキシが未設定です]] * 2)
  end

  it "429 の Retry-After が通常の間隔より長ければ、それまで待つこと" do
    stub_request(:get, url).to_return(status: 429, headers: { "Retry-After" => "10800" })

    expect(sync.next_fetch_at).to eq(now + 3.hours)
  end

  it "0件が3回続いたら、本文が変わらなくても失敗として扱うこと" do
    stub_request(:get, url).to_return(body: rss)

    expect(Array.new(2) { sync.last_error }).to eq([nil, nil])
    expect(sync).to have_attributes(last_error: "記事が0件の状態が3回続いています", failure_count: 1, item_count: 0)
    expect(source.fetch_histories.last.result).to eq("failed")
  end

  it "読み取れない応答も残し、失敗として扱うこと" do
    stub_request(:get, url).to_return(body: "<html></html>")

    sync

    expect(source).to have_attributes(content_digest: nil, last_error: "RSS か Atom として読み取れませんでした")
    expect(source.fetch_results.sole.body).to eq("<html></html>")
  end

  it "取得している間に URL が変わったら、前の URL の結果で上書きしないこと" do
    stub_request(:get, url).to_return do
      Source::Writer.call(Source.find(source.id), url: "https://example.org/feed")
      { body: rss(rss_item(1)) }
    end

    sync

    expect(source).to have_attributes(url: "https://example.org/feed", content_digest: nil, last_succeeded_at: nil)
    expect(Entry.count).to eq(0)
  end
end
