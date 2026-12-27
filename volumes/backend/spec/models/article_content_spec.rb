RSpec.describe ArticleContent do
  it "取得した応答の本文と記事のページの本文のうち、長いほうを返すこと" do
    expect(described_class.new(body: "短い", page_body: "長い本文").longest_body).to eq("長い本文")
    expect(described_class.new(body: "長い本文", page_body: "短い").longest_body).to eq("長い本文")
  end

  it "片方しかなければ、ある方を返すこと" do
    expect(described_class.new(body: "本文").longest_body).to eq("本文")
    expect(described_class.new(page_body: "本文").longest_body).to eq("本文")
  end

  it "画面に出す本文は、形を残した本文のうち長いほうにし、LLM 向けの1行の本文は出さないこと" do
    content = described_class.new(body: "1行の長い本文", readable_body: "短い", page_readable_body: "ページ")

    expect(content.displayed_body).to eq("ページ")
    expect(described_class.new(body: "1行の長い本文").displayed_body).to be_nil
    expect(described_class.new(page_body: "1行の長い本文").displayed_body).to be_nil
    expect(described_class.new(page_body: "1行の長い本文", readable_body: "短い").displayed_body).to eq("短い")
  end

  it "X のポストは、記事のページの本文をそのまま画面に出すこと" do
    article = Article.new(normalized_url: "https://x.com/i/status/1")

    expect(described_class.new(article:, page_body: "著者: 文").displayed_body).to eq("著者: 文")
  end

  it "画面に出す本文は、画像の行を除いた長さで選ぶこと" do
    with_image = "短い文\n![](https://example.com/#{'a' * 100}.png)"

    expect(described_class.new(readable_body: with_image, page_readable_body: "画像のない長い文章").displayed_body)
      .to eq("画像のない長い文章")
  end

  it "画像の行を除くとき、コードの中の同じ形の行は残すこと" do
    code = "````\n```\n![a](b)\n````"

    expect(described_class.without_images("![](https://example.com/a.png)\n文\n#{code}\n![](https://exam"))
      .to eq("文\n#{code}\n")
    expect(described_class.without_images("```\n![a](b)")).to eq("```\n![a](b)")
  end

  it "画面に出す本文が上限に達していれば、切れたとみなすこと" do
    expect(described_class.new(readable_body: "あ" * 20_000)).to be_displayed_body_truncated
    expect(described_class.new(readable_body: "あ" * 19_999)).not_to be_displayed_body_truncated
    expect(described_class.new).not_to be_displayed_body_truncated
  end
end
