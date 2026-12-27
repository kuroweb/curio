RSpec.describe Article::SearchText::Writer do
  let(:article) { create_article(title: "題") }

  it "題名、冒頭の文章、本文をまとめて残し、2回目は新しくすること" do
    ArticlePreview.create!(article:, excerpt: "冒")
    content = ArticleContent.create!(article:, body: "本")
    described_class.call(article)
    expect(ArticleSearchText.sole.body).to eq("題題\n冒冒\n本本")

    content.update!(body: "新")
    described_class.call(article)

    expect(ArticleSearchText.sole.body).to eq("題題\n冒冒\n新新")
  end

  it "冒頭の文章と本文がない記事は、題名だけを残すこと" do
    described_class.call(article)

    expect(ArticleSearchText.sole.body).to eq("題題")
  end
end
