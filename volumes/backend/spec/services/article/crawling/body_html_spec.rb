RSpec.describe Article::Crawling::BodyHtml do
  def convert(html)
    described_class.parse(html, base: "https://example.com/a/")
  end

  it "飾り、リンク、改行を残し、許可していないタグと属性を除くこと" do
    html = '<div class="x"><p style="color:red" onclick="a()">これは<b>太字</b>と<i class="y">斜体</i>と' \
           "<code>x &lt; 1</code>。<br><span>次の" \
           '<a href="../b?c=1&amp;d=2" target="_blank" onmouseover="a()">行</a></span></p></div>'

    expect(convert(html)).to eq("<p>これは<strong>太字</strong>と<em>斜体</em>と<code>x &lt; 1</code>。<br>" \
                                '次の<a href="https://example.com/b?c=1&amp;d=2">行</a></p>')
  end

  it "スクリプトと、http と https 以外の URL を残さないこと" do
    html = '<p>文<a href="javascript:alert(1)">a</a><a href="data:text/html,x">b</a><a href=" JavaScript:x">c</a></p>' \
           '<script>alert(1)</script><style>p{}</style><svg onload="a()"><script>1</script></svg>' \
           '<img src="javascript:x" onerror="a()"><iframe src="javascript:x"></iframe>' \
           '<iframe srcdoc="<p>x</p>"></iframe>' \
           "<math><mtext><script>1</script></mtext></math><p>&lt;img src=x onerror=a()&gt;</p>"

    expect(convert(html)).to eq("<p>文abc</p><p>&lt;img src=x onerror=a()&gt;</p>")
  end

  it "ブロックと並んだ文字を段落で包み、空の行で段落を分けること" do
    expect(convert("書き出し<br><br>次の段落<h2><div>見出し <a href='#a'>#</a></div></h2><div>文<p>段落</p></div>"))
      .to eq("<p>書き出し</p><p>次の段落</p><h2>見出し</h2><p>文</p><p>段落</p>")
  end

  it "入れ子の箇条書きと、番号の始まりを残すこと" do
    expect(convert('<ol start="3"><li>一<ul><li>中</li></ul></li><li value="9">二</li></ol>'))
      .to eq('<ol start="3"><li><p>一</p><ul><li>中</li></ul></li><li value="9">二</li></ol>')
    expect(convert("<ul><li>一</li><ul><li>中</li></ul></ul>"))
      .to eq("<ul><li>一</li><li><ul><li>中</li></ul></li></ul>")
    expect(convert("<dl><div><dt>語</dt><dd>意味</dd></div></dl>")).to eq("<dl><dt>語</dt><dd>意味</dd></dl>")
  end

  it "コードの行の並びを残し、ページが示す言語を付け、行番号を除くこと" do
    code = "<span>def a</span>\n  <span>1</span><br>end\n"

    expect(convert(%(<div data-lang="Ruby"><pre><code>\n#{code}</code></pre></div>)))
      .to eq(%(<pre><code data-language="ruby">def a\n  1\nend</code></pre>))
    expect(convert(%(<pre class="language-js">let a</pre><pre>1\n2\n3</pre><pre>a &lt; b</pre>)))
      .to eq(%(<pre><code data-language="js">let a</code></pre><pre><code>a &lt; b</code></pre>))
  end

  it "表の見出しの行と結合したセルを残し、レイアウトのための表はほどくこと" do
    expect(convert('<table class="x"><tr><th colspan="2">題</th></tr>' \
                   '<tr><td>a</td><td rowspan="999">b</td></tr></table>'))
      .to eq('<table><thead><tr><th colspan="2">題</th></tr></thead>' \
             '<tbody><tr><td>a</td><td rowspan="50">b</td></tr></tbody></table>')
    expect(convert("<table><tr><td><pre>code</pre></td></tr></table>")).to eq("<pre><code>code</code></pre>")
  end

  it "画像の大きさは、属性か style に、幅と高さが数で書いてあるときだけ残すこと" do
    { 'width="608" height="197.27"' => ' width="608" height="197"',
      'style="width:480px;height:320px;"' => ' width="480" height="320"',
      'width="360" style="max-width: 100%; height: 120px"' => "", 'width="700" height="auto"' => "",
      'width="100%" height="100%"' => "", 'width="0" height="300"' => "",
      'style="width:1px;height:2px\" onload=\"alert(1)"' => "" }.each do |attributes, size|
      expect(convert("<img src='/a.png' #{attributes}>"))
        .to eq(%(<figure><img src="https://example.com/a.png" alt=""#{size}></figure>))
    end
  end

  it "画像を1枚ずつ figure に入れ、説明を最後の画像に付けること" do
    html = '<figure><img src="a.png" width="800" height="600" alt="図"><img data-src="b.png" src="x.gif">' \
           '<figcaption>説明 <a href="/c">出典</a></figcaption></figure><p>前<img src="c.png">後</p><img src="a.png">'

    expect(convert(html))
      .to eq('<figure><img src="https://example.com/a/a.png" alt="図" width="800" height="600"></figure>' \
             '<figure><img src="https://example.com/a/b.png" alt="">' \
             '<figcaption>説明 <a href="https://example.com/c">出典</a></figcaption></figure>' \
             '<p>前</p><figure><img src="https://example.com/a/c.png" alt=""></figure><p>後</p>')
  end

  it "画像ではない figure の説明と、折りたたみの題を残すこと" do
    expect(convert("<figure><blockquote>引用</blockquote><figcaption>出典</figcaption></figure>" \
                   "<details><summary>題</summary>中身</details>"))
      .to eq("<figure><blockquote><p>引用</p></blockquote><figcaption>出典</figcaption></figure>" \
             "<details><summary>題</summary><p>中身</p></details>")
  end

  it "注意書きの枠を残し、先頭の印と、ほかの aside と、見えない文字を除くこと" do
    text = "本文の文章。" * 5
    expect(convert('<aside class="msg message"><span>!</span><div><p>注意</p></div></aside>' \
                   "<aside class='share'>共有</aside><p>#{text}<span class='sr-only'>読み上げ</span></p>"))
      .to eq("<aside><p>注意</p></aside><p>#{text}</p>")
    expect(convert("<div class='note'><p>#{text}</p></div>")).to eq("<p>#{text}</p>")
  end

  it "埋め込みを、行き先の分かるリンクにすること" do
    html = '<iframe src="https://www.youtube.com/embed/abcdefghijk?rel=0" title="動画の題"></iframe>' \
           '<iframe src="https://embed.example.com/x" data-content="https%3A%2F%2Fexample.org%2Fcard"></iframe>' \
           '<iframe src="https://example.com/pixel" width="0" height="0"></iframe><video><source src="v.mp4"></video>'

    expect(convert(html))
      .to eq('<p data-kind="embed"><a href="https://www.youtube.com/watch?v=abcdefghijk">動画の題</a></p>' \
             '<p data-kind="embed"><a href="https://example.org/card">example.org/card</a></p>' \
             '<p data-kind="embed"><a href="https://example.com/a/v.mp4">example.com/a/v.mp4</a></p>')
  end

  it "Zenn の図を、元の文のコードにすること" do
    html = '<iframe src="https://embed.zenn.studio/mermaid#x" data-content="A%5B%22a%2Bb%22%5D%20--%3E%20B"></iframe>'

    expect(convert(html)).to eq('<pre><code data-language="mermaid">A["a+b"] --&gt; B</code></pre>')
    expect(convert('<iframe src="https://embed.zenn.studio/mermaid#x"></iframe>')).to be_nil
  end

  it "X の埋め込みを、発言者、@ID、日時、本文の分かる形にすること" do
    html = '<blockquote class="twitter-tweet"><p lang="ja">本文<br><br>' \
           '<a href="https://t.co/b">pic.twitter.com/b</a></p>&mdash; 名前 (仮) (@some_id) ' \
           '<a href="https://x.com/some_id/status/1">December 25, 2026</a></blockquote>'

    expect(convert(html))
      .to eq('<article><header><strong>名前 (仮)</strong> <a href="https://x.com/some_id">@some_id</a> ' \
             '<a href="https://x.com/some_id/status/1">December 25, 2026</a></header>' \
             '<p>本文</p><p><a href="https://t.co/b">pic.twitter.com/b</a></p></article>')
  end

  it "タグと URL を数えずに、文字の数で切り、タグを閉じること" do
    stub_const("ArticleContent::MAX_READABLE_LENGTH", 5)

    expect(convert('<p><a href="https://example.com/long">一二三</a></p><ul><li>四<b>五六</b>七</li><li>八</li></ul><hr>'))
      .to eq('<p><a href="https://example.com/long">一二三</a></p><ul><li>四<strong>五</strong></li></ul>')
  end

  it "文字がなければ nil にすること" do
    expect(convert("<p> </p><div><span></span></div>")).to be_nil
    expect(convert(nil)).to be_nil
  end
end
