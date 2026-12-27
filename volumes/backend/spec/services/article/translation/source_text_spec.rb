RSpec.describe Article::Translation::SourceText do
  def blocks(html)
    described_class.new(html).blocks.map { |block| [block.tag, block.text] }
  end

  it "段落、見出し、箇条書きの項目、表のセル、引用、図の説明を、1つずつブロックにすること" do
    html = "<h2>Usage</h2><p>Run it.</p><ul><li>One<ul><li>Two</li></ul></li></ul>" \
           "<table><tr><th>Name</th><td>Fast</td></tr></table><blockquote><p>Quote</p></blockquote>" \
           "<figure><img src=\"a.png\"><figcaption>Figure</figcaption></figure>Loose"

    expect(blocks(html)).to eq([%w[h2 Usage], ["p", "Run it."], %w[li One], %w[li Two], %w[th Name], %w[td Fast],
                                %w[p Quote], %w[figcaption Figure], %w[p Loose]])
  end

  it "文の中のタグを、番号の印にすること" do
    html = "<p>See <a href=\"https://example.com/\">the <strong>docs</strong></a><br>\n  and <code>a &lt; b</code>.</p>"

    expect(blocks(html)).to eq([["p", "See <1>the <2>docs</2></1><3/> and <4>a < b</4>."]])
  end

  it "コード、埋め込み、文字のないブロック、コードだけのブロックは訳さないこと" do
    html = "<pre><code>run</code></pre><p data-kind=\"embed\"><a href=\"https://example.com/v\">Video</a></p>" \
           "<figure><img src=\"a.png\" alt=\"Alt\"></figure><p>---</p><p><code>bundle add</code></p>"

    expect(blocks(html)).to eq([])
  end

  it "ポストの発言者と日時は訳さず、本文だけを訳すこと" do
    expect(blocks("<article><header><strong>Alice</strong> May 1</header><p>Hello</p></article>")).to eq([%w[p Hello]])
  end

  it "原文に印と同じ文字があるブロックは訳さないこと" do
    expect(blocks("<p>Use &lt;1&gt; here</p><p>Next</p>")).to eq([%w[p Next]])
  end
end
