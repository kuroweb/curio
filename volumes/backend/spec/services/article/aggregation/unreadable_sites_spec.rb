RSpec.describe Article::Aggregation::UnreadableSites do
  def unreadable_article(url, page_error: "HTTP 403")
    article = create_article(create_source(url: "https://example.org/#{SecureRandom.hex}"), normalized_url: url)
    ArticlePreview.create!(article:, page_error:, last_error: "HTTP 403")
  end

  it "ページを読めなかった記事を、www. を除いたホスト名ごとに数え、多い順に返すこと" do
    unreadable_article("https://b.example/1")
    unreadable_article("https://a.example/1")
    unreadable_article("https://www.nytimes.com/1")
    unreadable_article("https://nytimes.com/2")
    unreadable_article("https://example.com/1", page_error: nil)

    expect(described_class.call).to eq([{ domain: "nytimes.com", article_count: 2 },
                                        { domain: "a.example", article_count: 1 },
                                        { domain: "b.example", article_count: 1 }])
  end
end
