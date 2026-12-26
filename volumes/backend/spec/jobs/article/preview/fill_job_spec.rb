RSpec.describe Article::Preview::FillJob do
  it "冒頭の文章がまだない記事に、取得済みの本文から少しずつ作ること" do
    stub_const("Article::Preview::Filler::BATCH_SIZE", 2)
    articles = Array.new(3) { create_article(create_source(url: "https://example.com/#{SecureRandom.hex}")) }
    ArticleContent.create!(article: articles[0], body: "本文" * 20)

    described_class.perform_now
    expect(ArticlePreview.pluck(:article_id)).to match_array(articles.last(2).map(&:id))

    2.times { described_class.perform_now }
    expect(articles[0].preview.excerpt).to eq("本文" * 20)
    expect(ArticlePreview.count).to eq(3)
    expect(a_request(:any, /.*/)).not_to have_been_made
  end
end
