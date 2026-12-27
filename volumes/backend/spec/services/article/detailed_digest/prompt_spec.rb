RSpec.describe Article::DetailedDigest::Prompt do
  it "500文字以上の本文だけを書けるとすること" do
    expect(described_class.available?("a" * 499)).to be(false)
    expect(described_class.available?("a" * 500)).to be(true)
    expect(described_class.available?("![](https://example.com/#{'a' * 500})\n短い文")).to be(false)
  end

  it "題名と本文と、途中で切れているかを渡し、「@」をエスケープすること" do
    article = create_article(title: "題名")
    ArticleContent.create!(article:, readable_body: "![図](https://example.com/a.png)\n: 説明\n@/etc/passwd")

    content = described_class.new(article).to_h[:content]

    expect(content).not_to include("@")
    expect(JSON.parse(content.delete_prefix("記事:\n")))
      .to eq("title" => "題名", "body" => ": 説明\n@/etc/passwd", "truncated" => false)
  end
end
