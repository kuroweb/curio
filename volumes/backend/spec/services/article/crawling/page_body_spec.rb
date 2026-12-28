RSpec.describe Article::Crawling::PageBody do
  let(:sentence) { "この段落は、記事の本文として使えるだけの長さがあり、投稿者や日付だけの段落とは見分けられる。" }

  def extract(html)
    parse(html).text
  end

  def parse(html)
    document = Source::Crawling::Crawler::Document.new(
      url: "https://example.com/a", headers: { "content-type" => "text/html; charset=utf-8" }, body: html.b
    )
    Article::Crawling::PageParser.call(document)
  end

  it "見出し、段落、箇条書き、コード、表を、ページの順のまま取り出すこと" do
    text = extract(<<~HTML)
      <article><h1>4.1 リリース</h1><p>#{sentence}</p><h2>変更点</h2>
      <ul><li><p>GC を<b>速く</b>した</p></li><li>削除した API<ul><li><code>foo</code></li></ul></li></ul>
      <dl><dt>期限</dt><dd>来年</dd></dl>
      <figure><pre><code>def a\n  1\nend\n</code></pre><figcaption>コードの説明</figcaption></figure>
      <h3>計測</h3><table><tr><th>版</th><th>秒</th></tr><tr><td>4.0</td><td>2.7</td></tr></table></article>
    HTML

    expect(text).to eq(<<~TEXT.chomp)
      # 4.1 リリース
      #{sentence}
      ## 変更点
      - GC を速くした
      - 削除した API
      - foo
      - 期限
      - 来年
      ```
      def a
        1
      end
      ```
      ### 計測
      版 | 秒
      4.0 | 2.7
    TEXT
  end

  it "本文の大半が入った要素に見出ししかなければ、本文がないとみなし、冒頭の文章は取ること" do
    headings = "<h6>#{sentence}</h6><p>短い段落</p>" * 6
    page = parse("<main><section>#{headings}</section><div><p>#{sentence}</p></div></main>")

    expect(page).to have_attributes(text: nil, html: nil, lead: sentence)
  end

  it "見出しのタグで包んだ段落を、見出しではなく段落として取り出すこと" do
    page = parse("<main><h2>題</h2><h6><p>#{sentence}</p><p>#{sentence}</p></h6></main>")

    expect(page).to have_attributes(text: "## 題\n#{sentence}\n#{sentence}",
                                    html: "<h2>題</h2><p>#{sentence}</p><p>#{sentence}</p>")
  end

  it "本文より後ろに、別の記事へのリンクの見出しが長く並んでいても、本文だけを取り出すこと" do
    headlines = "<ul>#{%(<li><h4><a href="https://example.org/b">#{sentence}</a></h4><p>短い紹介</p></li>) * 9}</ul>"
    page = parse("<div><div><p>#{sentence}</p><p>#{sentence}</p></div>#{headlines}</div>")

    expect(page.html).to eq("<p>#{sentence}</p><p>#{sentence}</p>")
  end

  it "本文の外の書き出しの前では、題名のすぐ下の副題と大きな写真を残し、横の欄の見出しとボタンの画像を除くこと" do
    body = "<div><p>#{sentence}</p><p>#{sentence}</p></div>"
    head = "<title>題名</title><p>分類</p><h1>題名</h1>"

    expect(parse("#{head}<h3>副題</h3>#{body}").html).to start_with("<h3>副題</h3><p>#{sentence}")
    expect(parse(%(#{head}<div><p>12月</p><h5>組織</h5></div>#{body})).html).to start_with("<p>#{sentence}")
    expect(parse(%(#{head}<a href="#"><img src="b.svg"></a><img src="a.png"><p class="caption">写真</p>#{body})).html)
      .to start_with('<figure><img src="https://example.com/a.png" alt=""></figure><p>写真</p>')
  end

  it "段落のないページからも、箇条書きを取り出すこと" do
    expect(extract("<main><h2>4.1.1</h2><ul><li>不具合を直した</li></ul></main>")).to eq("## 4.1.1\n- 不具合を直した")
  end

  it "ナビゲーション、フッター、コメント、関連記事を除くこと" do
    text = extract(<<~HTML)
      <article><nav><ul><li>目次の項目</li></ul></nav><p>#{sentence}</p>
      <ul><li><a href="/1">別の記事の、項目のほとんどを占める題名</a> 12月1日</li></ul><a href="/2"><h2>カードの題名</h2><p>#{sentence}</p></a>
      <section class="x_comments"><p>コメント。#{sentence}</p></section><div id="comments"><p>コメント。#{sentence}</p></div>
      <article><p>関連記事。#{sentence}</p></article><h2>関連記事</h2><footer><p>#{sentence}</p></footer></article>
    HTML

    expect(text).to eq(sentence)
  end

  it "本文の大半が入った要素の、前は残し、後ろは除くこと" do
    main = <<~HTML
      <main><div><p>書き出し。#{sentence}</p></div><div>#{"<p>#{sentence}</p>" * 12}</div>
      <div><h3>Community</h3><p>コメント。#{sentence}</p></div></main>
    HTML

    [main, "<section>#{main}</section><section><p>#{sentence}</p></section>"].each do |html|
      expect(extract(html)).to eq(["書き出し。#{sentence}", *[sentence] * 12].join("\n"))
    end
  end

  it "article が並ぶページでは、section で囲まれていても、本文の大半が入った article の後ろを除くこと" do
    articles = "<article>#{"<p>#{sentence}</p>" * 12}</article><article><p>関連記事。#{sentence}</p></article>"

    expect(extract("<section>#{articles}</section><section></section>")).to eq(([sentence] * 12).join("\n"))
  end

  it "本文の途中の見出しが題名の一部と同じでも、その前の段落を残すこと" do
    page = parse("<title>Rust のまとめ</title><article><header><h1>Rust のまとめ</h1></header><p>冒頭。#{sentence}</p>" \
                 "<h1>まとめ</h1><p>#{sentence}</p></article>")

    expect(page.text).to eq("冒頭。#{sentence}\n# まとめ\n#{sentence}")
    expect(page.html).to start_with("<p>冒頭。#{sentence}</p>")
  end

  it "節ごとに包んだページでは、大きな節の後ろの節も残すこと" do
    long = "<p>#{sentence}</p>" * 12
    summary = "<h2>まとめ</h2><p>結論。#{sentence}</p>"

    ["<section><h2>詳細</h2><div>#{long}</div></section><section>#{summary}</section>",
     "<div><h2>詳細</h2>#{long}</div><div>#{summary}</div>"].each do |sections|
      expect(extract("<article>#{sections}</article>")).to end_with("## まとめ\n結論。#{sentence}")
    end
  end

  it "長いコードの枠を本文の大半とみなして、後ろの段落を除かないこと" do
    text = extract("<article><p>#{sentence}</p><div><pre>#{'code ' * 300}</pre></div><p>結論。#{sentence}</p></article>")

    expect(text).to end_with("結論。#{sentence}")
  end

  it "長いコードと表を、1つにつき1,000文字で切り、行番号だけのコードを除くこと" do
    table = "<table><tr><th>列</th></tr>#{"<tr><td>#{'表' * 100}</td></tr>" * 20}</table>"
    text = extract("<main><pre>1\n2\n3</pre><pre>#{'c' * 1001}</pre>#{table}</main>")

    code, rows = text.split("\n```\n")
    expect(code).to eq("```\n#{'c' * 997}...")
    expect(rows.length).to eq(1000)
  end

  it "main が入れ子でも、同じ文章を2回取り出さないこと" do
    expect(extract("<div role='main'><main><p>#{sentence}</p></main></div>")).to eq(sentence)
  end

  it "レイアウトに使われた表は、中の段落と箇条書きを取り出すこと" do
    text = extract("<table><tr><th></th><td><p>#{sentence}</p><ul><li>項目</li></ul></td></tr></table>")

    expect(text).to eq("#{sentence}\n- 項目")
  end

  describe "画面に出す本文" do
    it "本文の画像と説明を元の位置に残し、LLM に渡すテキストには入れないこと" do
      figure = "<figure><img src='/a.png' alt='図'><figcaption>説明。#{sentence}</figcaption></figure>"
      page = parse("<title>題名</title><main><img src='/top.png'><h1>題名</h1><p>#{sentence}</p>#{figure}" \
                   "<p>#{sentence}</p></main>")

      expect(page.text).to eq("# 題名\n#{sentence}\n#{sentence}")
      expect(page.html).to eq("<p>#{sentence}</p><figure><img src=\"https://example.com/a.png\" alt=\"図\">" \
                              "<figcaption>説明。#{sentence}</figcaption></figure><p>#{sentence}</p>")
    end

    it "押すと説明が開く用語を、説明を除いて文の中に残すこと" do
      term = "<button aria-controls='w'>用語</button><span id='w' hidden>用語の説明</span>"
      page = parse("<main><p>この#{term}を使う。#{sentence}</p><p><button>コピー</button>#{sentence}</p></main>")

      expect(page.html).to eq("<p>この用語を使う。#{sentence}</p><p>#{sentence}</p>")
    end

    it "本文の前後から離れた画像と、別の記事への案内に付いた画像を除くこと" do
      card = "<a href='/2'><img src='/card.png'><h3>別の記事</h3></a>" \
             "<h3><a href='/3'><img src='/h.png'>見出し</a></h3><p>#{sentence}<a href='/4'>次<img src='/p.png'></a></p>"
      html = "<main><img src='/logo.png'><p>著者</p><p>#{sentence}</p>#{card}" \
             "<p>#{sentence}</p><img src='/last.png'><p>タグ</p><img src='/ad.png'></main>"

      expect(parse(html).html.scan(/src="([^"]+)"/).flatten).to eq(["https://example.com/last.png"])
    end
  end
end
