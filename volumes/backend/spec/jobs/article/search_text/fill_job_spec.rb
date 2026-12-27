RSpec.describe Article::SearchText::FillJob do
  it "検索用のテキストがまだない記事に、少しずつ作ること" do
    stub_const("Article::SearchText::Filler::BATCH_SIZE", 2)
    articles = Array.new(3) { create_article }

    described_class.perform_now
    expect(ArticleSearchText.pluck(:article_id)).to match_array(articles.last(2).map(&:id))

    2.times { described_class.perform_now }
    expect(ArticleSearchText.count).to eq(3)
  end
end
