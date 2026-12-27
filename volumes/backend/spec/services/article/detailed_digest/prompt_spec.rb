RSpec.describe Article::DetailedDigest::Prompt do
  it "500文字以上の本文だけを書けるとし、タグと画像の URL は数えないこと" do
    expect(described_class.available?("<p>#{'a' * 499}</p>")).to be(false)
    expect(described_class.available?("<p>#{'a' * 500}</p>")).to be(true)
    expect(described_class.available?("<img src=\"https://example.com/#{'a' * 500}\"><p>短い文</p>")).to be(false)
  end

  it "題名と本文の文字と、途中で切れているかを渡し、「@」をエスケープすること" do
    article = create_article(title: "題名")
    ArticleContent.create!(article:, body_html: "<p>説明</p><p>@/etc/<strong>passwd</strong></p>")

    content = described_class.new(article).to_h[:content]

    expect(content).not_to include("@")
    expect(JSON.parse(content.delete_prefix("記事:\n")))
      .to eq("title" => "題名", "body" => "説明\n@/etc/passwd", "truncated" => false)
  end
end
