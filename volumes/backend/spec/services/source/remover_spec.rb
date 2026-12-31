RSpec.describe Source::Remover do
  let(:source) { create_source }
  let(:other) { create_source(url: "https://example.org/feed") }

  it "その情報源だけから集めた記事を、反応や紙面の候補の記録と一緒に消すこと" do
    article = create_article(source)
    ArticleContent.create!(article:, body: "本文")
    ArticlePreview.create!(article:)
    ArticleThumbnail.create!(article:, image: "a")
    ArticleDigest.create!(article:)
    article.reading_aids.create!(kind: "translation", source_digest: "a")
    article.images.create!(url: "https://example.com/a.png")
    article.social_counts.create!(kind: "hatena_bookmark", count: 1)
    article.article_fields.create!(field: Field.create!(name: "料理", normalized_name: "料理"), position: 1)
    Article::SearchText::Writer.call(article)
    Feedback::Reaction::Writer.call(article_id: article.id, kind: "opened")
    edition = Edition.create!(issued_on: Edition.today, status: :published)
    edition.edition_articles.create!(article:)
    source.fetch_results.create!(url: source.url, body: "a", content_digest: "a", fetched_at: Time.current)
    source.fetch_histories.create!(result: "changed", duration_ms: 1)

    described_class.call(source)

    expect([Source, Entry, Article, ArticleContent, ArticlePreview, ArticleThumbnail,
            ArticleSearchText, ArticleDigest, ArticleField, ArticleReadingAid, ArticleImage, ArticleSocialCount,
            Reaction, EditionArticle, FetchResult, FetchHistory].map(&:count))
      .to all(eq(0))
  end

  it "タブの中身から外し、タブは残すこと" do
    tab = create_tab(sources: [source, other])

    described_class.call(source)

    expect(tab.reload.sources).to eq([other])
  end

  it "ほかの情報源にも載った記事は、既読の状態と一緒に残すこと" do
    article = create_article(source, other, read_at: Time.current)
    kept = create_article(other)

    described_class.call(source)

    expect(Article.all).to contain_exactly(article, kept)
    expect(article.reload.entries.map(&:source)).to eq([other])
    expect(article.read_at).to be_present
  end
end
