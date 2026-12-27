RSpec.describe ArticleContent do
  it "取得した応答の本文と記事のページの本文のうち、長いほうを返すこと" do
    expect(described_class.new(body: "短い", page_body: "長い本文").longest_body).to eq("長い本文")
    expect(described_class.new(body: "長い本文", page_body: "短い").longest_body).to eq("長い本文")
  end

  it "片方しかなければ、ある方を返すこと" do
    expect(described_class.new(body: "本文").longest_body).to eq("本文")
    expect(described_class.new(page_body: "本文").longest_body).to eq("本文")
  end

  it "画面に出す本文は、タグと URL を除いた文字が多いほうにし、LLM 向けの1行の本文は出さないこと" do
    page = "<p>画像のない長い文章</p>"
    content = described_class.new(body: "1行の長い本文", page_body_html: page,
                                  body_html: %(<p><a href="https://example.com/#{'a' * 100}">短い文</a></p>))

    expect(content.displayed_body).to eq(page)
    expect(described_class.new(body: "1行の長い本文", page_body: "1行の長い本文").displayed_body).to be_nil
  end

  it "HTML を残す前に読んだ X のポストは、文を1つの段落にすること" do
    article = Article.new(normalized_url: "https://x.com/i/status/1")

    expect(described_class.new(article:, page_body: "著者: a < b").displayed_body).to eq("<p>著者: a &lt; b</p>")
    expect(described_class.new(article:, page_body: "著者: 文", page_body_html: "<article></article>").displayed_body)
      .to eq("<article></article>")
  end

  it "画像の行を除くとき、コードの中の同じ形の行は残すこと" do
    code = "````\n```\n![a](b)\n````"

    expect(described_class.without_images("![](https://example.com/a.png)\n文\n#{code}\n![](https://exam"))
      .to eq("文\n#{code}\n")
    expect(described_class.without_images("```\n![a](b)")).to eq("```\n![a](b)")
  end

  it "画面に出す本文の文字が上限に達していれば、切れたとみなすこと" do
    expect(described_class.new(body_html: "<p>#{'あ' * 20_000}</p>")).to be_displayed_body_truncated
    expect(described_class.new(body_html: "<p>#{'あ' * 19_999}</p>")).not_to be_displayed_body_truncated
    expect(described_class.new).not_to be_displayed_body_truncated
  end
end
