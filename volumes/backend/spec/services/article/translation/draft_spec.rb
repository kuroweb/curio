RSpec.describe Article::Translation::Draft do
  let(:body) do
    "<h2>Usage</h2><pre><code>run</code></pre>" \
      "<p>See <a href=\"https://example.com/a\">the <strong>docs</strong></a> and <code>bundle add</code>.</p>"
  end
  let(:lines) { ["[1] 使い方", "[2] <3>bundle add</3> と<1><2>文書</2>の説明</1>を見る。"] }

  def translate(*lines, html: body)
    described_class.new(lines.join("\n"), source: Article::Translation::SourceText.new(html)).to_h[:body]
  end

  def error(*, **)
    translate(*, **)
    nil
  rescue Article::ReadingAid::InvalidError => e
    e.message
  end

  it "原文と同じ形にし、印を原文の要素に戻し、コードは原文のまま残すこと" do
    expect(translate(*lines)).to eq(
      "<h2>使い方</h2><pre><code>run</code></pre>" \
      "<p><code>bundle add</code> と<a href=\"https://example.com/a\"><strong>文書</strong>の説明</a>を見る。</p>"
    )
  end

  it "LLM が文の中のコードを書き換えても、原文のコードを使うこと" do
    expect(translate(lines[0], lines[1].sub("bundle add", "rm -rf"))).to eq(translate(*lines))
  end

  it "LLM がタグを書いても、文字として入れること" do
    expect(translate("[1] 使い方<script>alert(1)</script>", lines[1]))
      .to start_with("<h2>使い方&lt;script&gt;alert(1)&lt;/script&gt;</h2>")
  end

  it "画像と改行を、原文のものに戻すこと" do
    html = "<p>Look<br><img src=\"https://example.com/a.png\" alt=\"A\"> here</p>"

    expect(translate("[1] ここを<2/><1/>見る", html:))
      .to eq("<p>ここを<img src=\"https://example.com/a.png\" alt=\"A\"><br>見る</p>")
  end

  it "印が抜けるか、増えるか、閉じないか、別の印の外に移っていれば、使わないこと" do
    ["<1><2>文書</2></1>を見る。", "<1><2>文書</2></1>と <3>a</3> と <3>a</3>", "<1><2>文書</1></2>と <3>a</3>",
     "<1><2>文書</2>と <3>a</3>", "<1>説明</1><2>文書</2>と <3>a</3>", "<1><2>文書</2></1>と <3/>",
     "<1><2>文書</2><3>a</3></1>と <3>a</3>"].each do |text|
      expect(error(lines[0], "[2] #{text}")).to eq("リンクや太字の位置が原文と合いません")
    end
  end

  it "文字の向きを変える文字と制御文字を除くこと" do
    expect(translate("[1] 使\u202Eい方\u0007", lines[1])).to start_with("<h2>使い方</h2>")
  end

  it "「@」を書き換えて渡した \\u0040 が戻っていなければ「@」に戻し、原文に元からあるブロックはそのまま残すこと" do
    html = "<p>Open @/etc/hosts.</p><p>Write \\u0040 here.</p>"

    expect(translate("[1] \\u0040/etc/hosts を開く。", "[2] ここに \\u0040 と書く。", html:))
      .to eq("<p>@/etc/hosts を開く。</p><p>ここに \\u0040 と書く。</p>")
  end

  it "行が抜けるか、増えるか、入れ替わるか、途中で分かれていれば、使わないこと" do
    expect(error(lines[0])).to eq("訳していない行があります")
    expect(error("[1]", lines[1])).to eq("訳していない行があります")
    [[*lines, "[9] 追加"], lines.reverse, [*lines, lines[1]], ["以下が訳です", *lines],
     [lines[0], "続き", lines[1]]].each do |changed|
      expect(error(*changed)).to eq("訳の行が原文と合いません")
    end
  end

  it "原文にない URL か、長い文が足されていれば、使わないこと" do
    expect(error("[1] 使い方 https://evil.example.com/", lines[1])).to eq("原文にない URL があります")
    expect(error("[1] #{'使い方' * 30}", lines[1])).to eq("原文にない文があります")
  end

  it "日本語になっていなければ、使わないこと" do
    expect(error("[1] Usage", "[2] See <1>the <2>docs</2></1> and <3>bundle add</3>.")).to eq("日本語になっていません")
  end
end
