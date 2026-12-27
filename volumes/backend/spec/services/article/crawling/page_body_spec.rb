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

    expect(page).to have_attributes(text: nil, readable: nil, lead: sentence)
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

  describe "記事を読む画面に出すテキスト" do
    it "短い段落、改行、箇条書きの入れ子と番号、コードと表の全体を残すこと" do
      code = "puts 1\n" * 200
      text = parse(<<~HTML).readable
        <title>題名 - サイト</title><article><h1>題名</h1><p>著者</p><p>#{sentence}</p><p>次の例を見る</p><pre>#{code}</pre>
        <ol start="2"><li>二<ul><li>中</li></ul></li><li>三</li></ol><p>一行目<br>二行目</p>
        <table><tr><th>版</th><th>値</th></tr><tr><td colspan="2">a|b</td></tr></table><p>#{sentence}</p><p>タグ</p></article>
      HTML

      expect(text).to eq(<<~TEXT.chomp)
        #{sentence}
        次の例を見る
        ```
        #{code.strip}
        ```
        2. 二
          - 中
        3. 三
        一行目
        二行目
        | 版 | 値 |
        | --- | --- |
        | a\\|b |  |
        #{sentence}
      TEXT
    end

    it "行をまたいで結合したセルがあっても、列をずらさないこと" do
      table = "<tr><th rowspan='2'>a</th><td>b</td></tr><tr><td>c</td></tr>"

      expect(parse("<main><table>#{table}</table></main>").readable).to eq("| a | b |\n|  | c |")
    end

    it "コードの中に ``` があれば、それより長い印で囲むこと" do
      expect(parse("<main><pre>```\na\n```</pre></main>").readable).to eq("````\n```\na\n```\n````")
    end

    it "書き出しより前の短い段落は、文だけを残すこと" do
      expect(parse("<main><p>12月1日</p><p>こんにちは。</p><p>#{sentence}</p></main>").readable)
        .to eq("こんにちは。\n#{sentence}")
    end

    it "本文の画像を元の位置に残し、LLM に渡すテキストには入れないこと" do
      figure = "<figure><img src='/a.png' alt='図'><figcaption>説明。#{sentence}</figcaption></figure>"
      page = parse("<title>題名</title><main><img src='/top.png'><h1>題名</h1><p>#{sentence}</p>#{figure}" \
                   "<p>#{sentence}</p></main>")

      expect(page.text).to eq("# 題名\n#{sentence}\n#{sentence}")
      expect(page.readable).to eq(<<~TEXT.chomp)
        ![](https://example.com/top.png)
        #{sentence}
        ![図](https://example.com/a.png)
        : 説明。#{sentence}
        #{sentence}
      TEXT
    end

    it "Togetter のまとめから、投稿の写真を取り出すこと" do
      photo = "<figure class='list_photo'><a href='/photo'><img data-s='1' src='/p.gif'></a></figure>"
      script = %(<script>var usedImages = ["p1\\/icon.jpg","mAb_1-c.jpg:medium"];</script>)

      expect(parse("#{script}<main><p>#{sentence}</p>#{photo}<img data-s='0' src='/p.gif'></main>").readable)
        .to eq("#{sentence}\n![](https://pbs.twimg.com/media/Ab_1-c.jpg:medium)\n![](https://example.com/p.gif)")
    end

    it "本文の前後から離れた画像と、別の記事への案内に付いた画像を除くこと" do
      card = "<a href='/2'><img src='/card.png'><h3>別の記事</h3></a>" \
             "<h3><a href='/3'><img src='/h.png'>見出し</a></h3><p>#{sentence}<a href='/4'>次<img src='/p.png'></a></p>"
      html = "<main><img src='/logo.png'><p>著者</p><p>#{sentence}</p>#{card}" \
             "<p>#{sentence}</p><img src='/last.png'><p>タグ</p><img src='/ad.png'></main>"

      expect(parse(html).readable).to eq("#{sentence}\n### 見出し\n#{sentence}次\n#{sentence}\n![](https://example.com/last.png)")
    end
  end
end
