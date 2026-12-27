RSpec.describe Source::Crawling::FeedBody do
  def text(html)
    described_class.call(html, base: "https://example.com/")
  end

  it "見出し、段落、箇条書き、コードを、並びの順のまま、短いものも残すこと" do
    html = "<h2><a href='/a'>見出し</a></h2><p>短い<b>文</b></p><ul><li><a href='/b'>リンク</a></li></ul>" \
           "<div><pre><code>a\n  b</code></pre></div><blockquote>引用</blockquote>" \
           "<figure><figcaption>説明</figcaption></figure>"

    expect(text(html)).to eq("## 見出し\n短い文\n- リンク\n```\na\n  b\n```\n引用")
  end

  it "段落の要素を使わずに書いた文も、改行で分けて残すこと" do
    expect(text("始まり<i>の</i>文<p>段落<br><br>次</p><!-- 注 -->終わり"))
      .to eq("始まりの文\n段落\n次\n終わり")
  end

  it "リンクで包んだ見出しと段落も残すこと" do
    expect(text("<a href='/a'><h3>題</h3><p>文</p></a>")).to eq("### 題\n文")
  end

  it "印と同じ文字で始まる段落には、印と見分けられるよう \\ を付けること" do
    lines = ["# of users", "- 注意", "1. はじめに", "| a |", "```", "![a", ": 注", "\\# a"]
    plain = ["#ruby", ":memo:", "-1 度", "2026.1 版", "`a` を使う", "\\a"]

    expect(text([*lines, *plain].map { |line| "<p>#{line}</p>" }.join))
      .to eq([*lines.map { |line| "\\#{line}" }, *plain].join("\n"))
  end

  it "段落の中とリンクの中の画像も、並びの順に残し、説明を次の行に書くこと" do
    html = "<p>文<img src='/a.png' alt='図 [1](甲)' width='800' height='600'></p>" \
           "<a href='/big'><img src='/b.png' width='800'></a>" \
           "<figure><img src='/c.png'><figcaption>説明</figcaption></figure><p>続き</p>"

    expect(text(html)).to eq(<<~TEXT.chomp)
      文
      ![図 [1] (甲)](https://example.com/a.png){width=800 height=600}
      ![](https://example.com/b.png)
      ![](https://example.com/c.png)
      : 説明
      続き
    TEXT
  end

  it "同じ画像は、2つ目から除くこと" do
    expect(text("<img src='/a.png'><p>文</p><img src='/a.png'><p>文</p>")).to eq("![](https://example.com/a.png)\n文\n文")
  end

  it "文字がなければ nil を返すこと" do
    expect([nil, "", "<img>"].map { |html| text(html) }).to all(be_nil)
  end
end
