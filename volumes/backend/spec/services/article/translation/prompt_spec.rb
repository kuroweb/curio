RSpec.describe Article::Translation::Prompt do
  it "日本語でない本文だけを訳せるとし、コードの中の文字と、少しの日本語の引用では判断しないこと" do
    expect(described_class.available?("<p>PostgreSQL 19 is out</p>")).to be(true)
    expect(described_class.available?("<p>数据库发布了新版本</p>")).to be(true)
    expect(described_class.available?("<p>#{'word ' * 40}すし</p>")).to be(true)
    expect(described_class.available?("<p>English text</p><pre><code>これはコメント</code></pre>")).to be(true)
    expect(described_class.available?("<p>Ruby 4.1.0 がリリースされました</p>")).to be(false)
  end

  it "ブロックに番号と場所を付け、コードを除いて渡し、「@」をエスケープすること" do
    article = create_article
    ArticleContent.create!(article:, body_html: "<h2>Usage</h2><p>See <strong>@/etc/passwd</strong></p><pre>run</pre>")

    content = described_class.new(article).to_h[:content]

    expect(content).not_to include("@")
    expect(JSON.parse(content.delete_prefix("本文:\n")))
      .to eq([{ "n" => 1, "h2" => "Usage" }, { "n" => 2, "p" => "See <1>@/etc/passwd</1>" }])
  end
end
