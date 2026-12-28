RSpec.describe ExcludedSite::Writer do
  let(:source) { create_source }

  def article(url, *sources, **)
    create_article(source, *sources, normalized_url: url, **)
  end

  it "登録し、すでにあるそのサイトの記事を、ほかの情報源に載ったものも取っておいたものも消すこと" do
    article("https://www.nytimes.com/1", saved_at: Time.current)
    article("https://nytimes.com/2", create_source(url: "https://example.org/feed"))
    kept = article("https://notnytimes.com/3")

    described_class.call("https://www.nytimes.com/")

    expect(ExcludedSite.sole.domain).to eq("nytimes.com")
    expect(Article.all).to contain_exactly(kept)
    expect(Entry.pluck(:article_id)).to eq([kept.id])
  end

  it "登録済みなら、何も消さずに断ること" do
    described_class.call("nytimes.com")
    article("https://nytimes.com/1")

    expect { described_class.call("www.nytimes.com") }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  context "情報源の取得と重なるとき" do
    self.use_transactional_tests = false

    after do
      [ArticleSearchText, ArticleContent, ArticlePreview, Entry, Article, FetchHistory, FetchResult, Source,
       ExcludedSite, Site].each(&:delete_all)
    end

    before do
      stub_resolver
      stub_proxies
    end

    it "登録の確定を待ってから、除外したサイトの記事を落とすこと" do
      stub_request(:get, source.url).to_return(body: rss(rss_item(1, link: "https://nytimes.com/1"), rss_item(2)))
      sync = nil

      ExcludedSite.transaction do
        described_class.call("nytimes.com")
        sync = Thread.new { Source.connection_pool.with_connection { Source::Crawling::Syncer.call(Source.find(source.id)) } }
        Timeout.timeout(10) { sleep 0.1 until waiting_for_lock? }
      end
      sync.value

      expect(Article.sole.title).to eq("記事2")
    end

    def waiting_for_lock?
      Article.uncached { Article.connection.select_value("SELECT EXISTS (SELECT 1 FROM pg_locks WHERE NOT granted)") }
    end
  end
end
