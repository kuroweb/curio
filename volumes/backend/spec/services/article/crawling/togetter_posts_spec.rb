RSpec.describe Article::Crawling::TogetterPosts do
  let(:html) do
    <<~HTML
      <link rel="next" href="https://togetter.com/li/1?page=2">
      <script>var usedImages = ["p1.jpg","mAbc-1.jpg:medium"];</script>
      <section class="tweet_box">
        <div class="type_markdown"><nav><ul><li>目次</li></ul></nav><h2>見出し<button>目次</button></h2><p>補足</p></div>
        <div class="list_box type_tweet"><span class="name"><a class="user_link" href="https://x.com/a"><img data-s="0">
          <strong>名前</strong><span class="status_name">@a_1</span></a></span>
          <p class="tweet"><span>1行目
        see <a href="https://t.co/a">a</a> now
        <a href="https://t.co/b">b</a> &lt;b&gt;</span>
          </p>
          <span class="status"><a class="link" href="https://x.com/a_1/status/1">2026-12-25 01:30:52</a></span>
          <figure class="list_photo"><img data-s="1" src="p.gif"></figure></div>
        <div class="type_markdown"><p>あとの文</p></div>
        <div class="list_box type_url"><a class="user_link"><strong>名前</strong></a><p class="emj">紹介の文</p></div>
        <figure class="list_box type_amazon"><p>広告</p></figure>
      </section>
    HTML
  end

  def next_url(html, base: "https://togetter.com/li/1")
    described_class.next_url(Nokogiri::HTML5.parse(html), base:)
  end

  it "投稿と、まとめた人の見出しと文を、発言者、日時、改行、写真を残して並びの順に取り出すこと" do
    root = described_class.call(Nokogiri::HTML5.parse(html))

    expect(Article::Crawling::BodyHtml.call(root, base: "https://togetter.com/li/1"))
      .to eq('<h2>見出し</h2><p>補足</p><article><header><strong>名前</strong> <a href="https://x.com/a_1">@a_1</a> ' \
             '<a href="https://x.com/a_1/status/1">2026-12-25 01:30:52</a></header>' \
             '<p>1行目<br>see <a href="https://t.co/a">a</a> now<br><a href="https://t.co/b">b</a> &lt;b&gt;</p>' \
             '<figure><img src="https://pbs.twimg.com/media/Abc-1.jpg:medium" alt=""></figure></article><p>あとの文</p>')
  end

  it "続きのページの URL を、同じサイトの5ページ目までに限って返すこと" do
    expect(next_url(html)).to eq("https://togetter.com/li/1?page=2")
    expect(next_url(html.sub("page=2", "page=2&q=あ"))).to eq("https://togetter.com/li/1?page=2&q=あ")
    expect(next_url(html.sub("page=2", "page=6"))).to be_nil
    expect(next_url(html, base: "https://example.com/")).to be_nil
    expect(next_url(html, base: "https://togetter.com/li/1?page=2")).to be_nil
    expect(next_url(html, base: "https://togetter.com/li/1?page=3")).to be_nil
    expect(next_url('<link rel="next" href="/li/1?page=2"><p>文</p>')).to be_nil
  end

  it "まとめのページでなければ nil にすること" do
    expect(described_class.call(Nokogiri::HTML5.parse("<p>文</p>"))).to be_nil
  end
end
