RSpec.describe Source::Crawling::HtmlParser do
  def parse(body, link_selector: "main a", content_type: "text/html; charset=utf-8")
    document = Source::Crawling::Crawler::Document.new(url: "https://example.com/news/",
                                                       headers: { "content-type" => content_type }, body: body.b)
    described_class.call(document, link_selector:)
  end

  it "セレクターに当てはまるリンクから、見出しの題名、絶対 URL、同じ項目の日付を読み取ること" do
    items = parse(<<~HTML, link_selector: "main li a:has(h3)")
      <main><p>2026-12-27</p><ul>
        <li><a href="/news/a?utm_source=x"><h3>記事&nbsp;<b>A</b></h3><p>説明</p></a><a href="/policy">分類</a><time>Dec 5, 2026</time>
          <a href="/news/a"><h3>同じ記事</h3></a></li>
        <li><a href="b"><h3>記事B</h3></a><time datetime="2026-12-21T10:00:00+09:00">今日</time></li>
      </ul></main>
    HTML

    expect(items.map(&:title)).to eq(["記事B", "記事 A"])
    expect(items.last).to have_attributes(
      identifier: "url:https://example.com/news/a", url: "https://example.com/news/a?utm_source=x",
      normalized_url: "https://example.com/news/a", body: nil, image_url: nil, published_at: Time.utc(2026, 12, 5)
    )
    expect(items.first).to have_attributes(url: "https://example.com/news/b", published_at: Time.utc(2026, 12, 21, 1))
  end

  it "リンクの中にある日付を読み取り、文に含まれる日付は使わないこと" do
    items = parse('<main><a href="/1"><h2>記事1</h2><p>December 17, 2026</p></a><a href="/2">2026年1月1日に施行</a></main>')

    expect(items.map(&:published_at)).to eq([Time.utc(2026, 12, 17), nil])
  end

  it "ほかの記事の日付や、一覧の外の日付を使わないこと" do
    expect(parse('<main><time>2026-12-01</time><a href="/1">記事1</a></main>').sole.published_at).to be_nil
    items = parse('<main><li><a href="/1">記事1</a></li><li><a href="/2">記事2</a><time>2026-12-01</time></li></main>')
    expect(items.to_h { |item| [item.title, item.published_at] }).to eq("記事1" => nil, "記事2" => Time.utc(2026, 12, 1))
  end

  it "公開日のない記事は、一覧の先頭から20件までにすること" do
    items = parse("<main>#{(1..25).map { |i| %(<p><a href="/#{i}">記事#{i}</a></p>) }.join}</main>")

    expect(items.map(&:title)).to eq((1..20).map { |i| "記事#{i}" })
  end

  it "文字のないリンクと、http と https 以外のリンクを除き、0件も読み取れること" do
    items = parse(<<~HTML)
      <main><a href="/1"><img alt="画像"></a><a href="/1">記事1</a><a href="javascript:a()">b</a><a>c</a></main>
    HTML

    expect(items.map(&:title)).to eq(%w[記事1])
    expect(parse("<main></main>")).to eq([])
  end

  it "HTML でない応答と、解析できない HTML は、理由を付けて失敗すること" do
    expect { parse("{}", content_type: "application/json") }.to raise_error(Source::Crawling::Error, /HTML のページではありません/)
    expect { parse("<div>" * 1000) }.to raise_error(Source::Crawling::Error, /読み取れませんでした/)
  end
end
