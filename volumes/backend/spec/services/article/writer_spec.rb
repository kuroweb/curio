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

  it "記事のページの本文を、RSS の本文で書き換えないこと" do
    described_class.call(source, [item], seen_at:)
    ArticleContent.sole.update!(page_body: "ページの本文")

    described_class.call(source, [item(body: "新しい本文")], seen_at:)

    expect(ArticleContent.sole).to have_attributes(body: "新しい本文", page_body: "ページの本文")
  end

  it "同じ GUID の記事の URL が変わっても、新しい記事を作らないこと" do
    described_class.call(source, [item], seen_at:)
    described_class.call(source, [item(url: "https://example.com/new", normalized_url: "https://example.com/new")],
                         seen_at:)

    expect(Article.count).to eq(1)
    expect(Entry.sole.url).to eq("https://example.com/new")
  end

  it "URL のない記事も、2回保存して増えないこと" do
    2.times { described_class.call(source, [item(url: nil, normalized_url: nil)], seen_at:) }

    expect(Article.sole.normalized_url).to be_nil
  end
end
