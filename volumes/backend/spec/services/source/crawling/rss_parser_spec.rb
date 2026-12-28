RSpec.describe Source::Crawling::RssParser do
  def parse(body, url: "https://example.com/feed.xml")
    described_class.call(Source::Crawling::Crawler::Document.new(url:, headers: {}, body: body.b))
  end

  it "RSS の記事を、HTML のタグを除いたテキストで読み取ること" do
    item = parse(rss(rss_item(1, title: "A &amp; B",
                                 description: "<h1>見出し</h1><p>本文</p><script>alert(1)</script>"))).first

    expect(item).to have_attributes(
      identifier: "guid:id-1", url: "https://example.com/1", title: "A & B", body: "見出し 本文",
      published_at: Time.utc(2026, 6, 1)
    )
  end

  it "本文が長い記事だけ、画面に出す本文も読み取ること" do
    long = "<h2>見出し</h2><p>#{'あ' * 1000}</p>"
    items = parse(rss(rss_item(1, description: long), rss_item(2)))

    expect(items.map(&:body_html)).to contain_exactly(long, nil)
  end

  it "Atom の記事では、rel=self より rel=alternate のリンクを選ぶこと" do
    item = parse(<<~XML).first
      <feed xmlns="http://www.w3.org/2005/Atom"><title>f</title><entry>
        <id>urn:1</id><title>題名</title><updated>2026-01-01T00:00:00Z</updated>
        <link rel="self" href="https://example.com/self"/><link rel="alternate" href="https://example.com/1"/>
        <content type="html">&lt;p&gt;本文&lt;/p&gt;</content>
      </entry></feed>
    XML

    expect(item).to have_attributes(identifier: "guid:urn:1", url: "https://example.com/1", title: "題名", body: "本文")
  end

  it "画像と分かる要素の URL だけを、画像として読み取ること" do
    elements = {
      '<enclosure url="/a" type="image/png" length="1"/>' => "https://example.com/a",
      '<enclosure url="/a.png?v=1" type="false" length="0"/>' => "https://example.com/a.png?v=1",
      '<enclosure url="/a.mp3" type="audio/mpeg" length="1"/>' => nil,
      '<media:thumbnail url="/t.jpg"/><media:content url="/c.jpg"/>' => "https://example.com/t.jpg",
      '<media:thumbnail url="/https%3A%2F%2Fa?t=a%2Cb"/>' => "https://example.com/https%3A%2F%2Fa?t=a%2Cb",
      '<media:content url="/c" medium="image"/>' => "https://example.com/c",
      '<media:content url="/c.jpg?w=1"/>' => "https://example.com/c.jpg?w=1",
      '<media:content url="/c.mp4" type="video/mp4"/>' => nil,
      '<media:content url="/c"/>' => nil,
      "" => nil
    }
    namespace = 'xmlns:media="http://search.yahoo.com/mrss/"'

    elements.each do |element, url|
      rss = "<rss version=\"2.0\" #{namespace}><channel><item><title>a</title>#{element}</item></channel></rss>"
      atom = "<feed xmlns=\"http://www.w3.org/2005/Atom\" #{namespace}><entry><title>a</title>#{element}</entry></feed>"

      expect(parse(rss).first.image_url).to eq(url)
      expect(parse(atom).first.image_url).to eq(url) unless element.include?("enclosure")
    end
  end

  it "はてなブックマークの数を読み取り、数でなければ、ないものとすること" do
    counts = ["73", "9" * 20].map { |count| "<hatena:bookmarkcount>#{count}</hatena:bookmarkcount>" }
    items = [*counts, ""].map.with_index do |count, index|
      "<item rdf:about=\"https://example.com/#{index}\"><title>a</title><link>https://example.com/#{index}</link>#{count}</item>"
    end
    rdf = <<~XML
      <rdf:RDF xmlns="http://purl.org/rss/1.0/" xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#"
        xmlns:hatena="http://www.hatena.ne.jp/info/xmlns#">#{items.join}</rdf:RDF>
    XML

    expect(parse(rdf).map(&:social_counts)).to eq([{ "hatena_bookmark" => 73 }, {}, {}])
  end

  it "UTF-8 以外の文字コードの RSS を読み取ること" do
    xml = rss(rss_item(1, title: "日本語")).sub("UTF-8", "EUC-JP").encode("EUC-JP")

    expect(parse(xml).first.title).to eq("日本語")
  end

  it "GUID がなければ正規化した URL を、それもなければ内容のハッシュを識別子にすること" do
    items = parse(rss({ title: "a", link: "HTTPS://Example.com:443/a?utm_source=rss&id=1" },
                      { title: "b", description: "c" }))

    expect(items.map(&:identifier)).to match(["url:https://example.com/a?id=1", /\Ahash:\h{64}\z/])
    expect(items.map(&:normalized_url)).to eq(["https://example.com/a?id=1", nil])
  end

  it "相対 URL を絶対 URL にし、http と https 以外のリンクは捨てること" do
    items = parse(rss({ title: "a", link: "/a" }, { title: "b", link: "javascript:alert(1)" }))

    expect(items.map(&:url)).to eq(["https://example.com/a", nil])
  end

  it "題名がなければ本文を題名にすること" do
    expect(parse(rss({ guid: "1", description: "<p>短い投稿</p>" })).first.title).to eq("短い投稿")
  end

  it "長すぎる GUID は、索引に載る長さにすること" do
    expect(parse(rss(rss_item(1, guid: "a" * 5000))).first.identifier).to match(/\Aguid:\h{64}\z/)
  end

  it "同じ識別子の記事は1件にすること" do
    expect(parse(rss(rss_item(1), rss_item(1))).size).to eq(1)
  end

  it "300件を超えたら、新しいものから300件を残すこと" do
    items = parse(rss(*(1..301).map { |i| rss_item(i, pubDate: (Time.utc(2026, 1, 1) + i.hours).httpdate) }))

    expect(items.size).to eq(300)
    expect(items.first.title).to eq("記事301")
    expect(items.last.title).to eq("記事2")
  end

  it "ありえない年の公開日は、不明として扱うこと" do
    expect(parse(rss(rss_item(1, pubDate: "0001-01-01T00:00:00Z"))).first.published_at).to be_nil
  end

  it "入れ子が深すぎる HTML でも読み取れること" do
    expect(parse(rss(rss_item(1, description: "#{'<div>' * 1000}深い"))).first.body).to eq("深い")
  end

  it "0件の RSS は空で返すこと" do
    expect(parse(rss)).to eq([])
  end

  it "RSS でも Atom でもない本文は失敗すること" do
    ["<!doctype html><html><body>404</body></html>", "",
     %({"version":"https://jsonfeed.org/version/1.1","items":[]})].each do |body|
      expect { parse(body) }.to raise_error(Source::Crawling::Error, "RSS か Atom として読み取れませんでした")
    end
  end

  it "途中で切れて1件も読み取れない RSS は、0件ではなく失敗にすること" do
    expect { parse(rss(rss_item(1)).split("</title><link>").first) }.to raise_error(Source::Crawling::Error, /壊れています/)
  end
end
