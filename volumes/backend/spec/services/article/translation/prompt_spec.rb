RSpec.describe Article::Translation::Prompt do
  def article_with(body)
    create_article.tap { |article| ArticleContent.create!(article:, readable_body: body) }
  end

  it "日本語でない本文だけを訳せるとし、コードの中の文字と、少しの日本語の引用では判断しないこと" do
    expect(described_class.available?("PostgreSQL 19 is out")).to be(true)
    expect(described_class.available?("数据库发布了新版本")).to be(true)
    expect(described_class.available?("#{'word ' * 40}すし")).to be(true)
    expect(described_class.available?("English text\n```\nこれはコメント\n```")).to be(true)
    expect(described_class.available?("Ruby 4.1.0 がリリースされました")).to be(false)
  end

  it "段落の行頭の \\ は外して渡すこと" do
    content = described_class.new(article_with("\\1. January\n1. Step")).to_h[:content]

    expect(JSON.parse(content.delete_prefix("本文:\n")).pluck("text")).to eq(["1. January", "1. Step"])
  end

  it "行に番号を付け、コードを訳す行と分けて渡し、「@」をエスケープすること" do
    content = described_class.new(article_with("See @/etc/passwd\n```\nrun\n```")).to_h[:content]

    expect(content).not_to include("@")
    expect(JSON.parse(content.delete_prefix("本文:\n")))
      .to eq([{ "n" => 1, "text" => "See @/etc/passwd" }, { "n" => 2, "code" => "```\nrun\n```" }])
  end
end
