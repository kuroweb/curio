RSpec.describe Article::Writer do
  let(:source) { create_source }
  let(:seen_at) { Time.utc(2026, 1, 1) }

  def item(attributes = {})
    Source::Crawling::Parser::Item.new(
      identifier: "guid:1", url: "https://example.com/1?utm_source=a", normalized_url: "https://example.com/1",
      title: "題名", body: "本文", image_url: nil, published_at: nil, **attributes
    )
  end

  it "別の情報源の同じ URL の掲載を、1つの記事に束ねること" do
    other = create_source(url: "https://example.org/feed")

    described_class.call(source, [item], seen_at:)
    described_class.call(other, [item(identifier: "guid:x")], seen_at:)

    expect(Article.sole.entries.pluck(:source_id)).to contain_exactly(source.id, other.id)
  end

  it "載っている記事が変わったら上書きし、初めて見た日時は変えないこと" do
    described_class.call(source, [item], seen_at:)
    new_count = described_class.call(source, [item(title: "新しい題名", body: "新しい本文")], seen_at: seen_at + 1.day)

    expect(new_count).to eq(0)
    expect(Article.sole).to have_attributes(title: "新しい題名", first_seen_at: seen_at)
    expect(ArticleContent.sole.body).to eq("新しい本文")
    expect(ArticleSearchText.containing([Article::SearchText::Normalizer.call("新しい本文")])).to exist
    expect(Entry.sole).to have_attributes(title: "新しい題名", first_seen_at: seen_at)
  end

  it "情報源ごとに公開日時が違うとき、取得の順によらず、いちばん早い日時を記事の公開日時にすること" do
    other = create_source(url: "https://example.org/feed")
    early = item(published_at: seen_at - 2.days)
    late = item(published_at: seen_at - 1.day)

    [[source, late], [other, early], [source, late]].each do |from, found|
      described_class.call(from, [found], seen_at:)
    end

    expect(Article.sole.published_at).to eq(early.published_at)
    expect(Entry.pluck(:published_at)).to contain_exactly(early.published_at, late.published_at)
  end

  it "情報源が公開日時を遅い日時に訂正したら、記事の公開日時も訂正すること" do
    [2.days, 1.day].each { |age| described_class.call(source, [item(published_at: seen_at - age)], seen_at:) }

    expect(Article.sole.published_at).to eq(seen_at - 1.day)
  end

  it "情報源が公開日時を示さなくなっても、記事の公開日時を消さないこと" do
    [seen_at - 1.day, nil].each { |published_at| described_class.call(source, [item(published_at:)], seen_at:) }

    expect(Article.sole.published_at).to eq(seen_at - 1.day)
  end

  it "記事のページの本文を、RSS の本文で書き換えないこと" do
    described_class.call(source, [item], seen_at:)
    ArticleContent.sole.update!(page_body: "ページの本文")

    described_class.call(source, [item(body: "新しい本文")], seen_at:)

    expect(ArticleContent.sole).to have_attributes(body: "新しい本文", page_body: "ページの本文")
  end

  it "画面に出す本文を残し、本文が短くなったら消すこと" do
    described_class.call(source, [item(body_html: "<p>あ</p>")], seen_at:)
    expect(ArticleContent.sole).to have_attributes(body_html: "<p>あ</p>")

    described_class.call(source, [item], seen_at:)
    expect(ArticleContent.sole).to have_attributes(body_html: nil)
  end

  it "同じ GUID の記事の URL が変わっても、新しい記事を作らないこと" do
    described_class.call(source, [item], seen_at:)
    described_class.call(source, [item(url: "https://example.com/new", normalized_url: "https://example.com/new")],
                         seen_at:)

    expect(Article.count).to eq(1)
    expect(Entry.sole.url).to eq("https://example.com/new")
  end

  it "応答にあった数を、取得のたびに書き換えること" do
    [3, 5].each do |count|
      described_class.call(source, [item(social_counts: { "hatena_bookmark" => count })], seen_at:)
    end

    expect(ArticleSocialCount.sole).to have_attributes(kind: "hatena_bookmark", count: 5, counted_at: seen_at)
  end

  it "URL のない記事も、2回保存して増えないこと" do
    2.times { described_class.call(source, [item(url: nil, normalized_url: nil)], seen_at:) }

    expect(Article.sole.normalized_url).to be_nil
  end

  context "別の情報源の保存と重なるとき" do
    self.use_transactional_tests = false

    after { [ArticleSearchText, ArticleContent, ArticlePreview, Entry, Article, Source].each(&:delete_all) }

    it "先に保存した情報源の確定を待ち、いちばん早い日時を記事の公開日時にすること" do
      other = create_source(url: "https://example.org/feed")
      described_class.call(source, [item(published_at: seen_at)], seen_at:)
      late = nil

      Article.transaction do
        described_class.call(other, [item(published_at: seen_at - 2.days)], seen_at:)
        late = Thread.new { save_in_other_connection(item(published_at: seen_at - 1.day)) }
        Timeout.timeout(10) { sleep 0.1 until waiting_for_lock? }
      end
      late.value

      expect(Article.sole.published_at).to eq(seen_at - 2.days)
    end

    def save_in_other_connection(found)
      Article.connection_pool.with_connection do
        Article.transaction { described_class.call(source, [found], seen_at:) }
      end
    end

    def waiting_for_lock?
      Article.uncached { Article.connection.select_value("SELECT EXISTS (SELECT 1 FROM pg_locks WHERE NOT granted)") }
    end
  end
end
