RSpec.describe Article::Crawling::PageParser do
  let(:sentence) { "この段落は、記事の本文の先頭として使えるだけの長さがあり、投稿者や日付だけの段落とは見分けられる。" }

  def parse(body, content_type: "text/html; charset=utf-8")
    described_class.call(
      Source::Crawling::Crawler::Document.new(url: "https://example.com/a/",
                                              headers: { "content-type" => content_type }, body: body.b)
    )
  end

  it "本文の段落と、共有用の画像の絶対 URL を読み取ること" do
    page = parse(<<~HTML)
      <head><meta name="description" content="A Blog post by someone"><meta property="og:image" content="../b c.png"></head>
      <body><p>#{'本文の外の段落' * 10}</p><article><header><p>#{'題名の下の段落' * 10}</p></header>
      <p>Posted by naruse on 25 Dec 2026</p><p>https://example.com/#{'a' * 50}</p>
      <p>#{sentence}</p><p>2つ目。<b>#{sentence}</b></p><script>alert(1)</script></article></body>
    HTML

    expect(page).to have_attributes(text: "#{sentence} 2つ目。#{sentence}", image_url: "https://example.com/b%20c.png")
  end

  it "article がなければ main、それもなければ body から読み取ること" do
    expect(parse("<p>外#{sentence}</p><main><p>#{sentence}</p></main>").text).to eq(sentence)
    expect(parse("<nav><p>外#{sentence}</p></nav><p>#{sentence}</p>").text).to eq(sentence)
  end

  it "本文の段落も画像もなければ、どちらも nil にすること" do
    expect(parse("<p>短い</p>")).to have_attributes(text: nil, image_url: nil)
  end

  it "公開日時を meta 要素から、なければ JSON-LD から読み取ること" do
    json_ld = ->(json) { %(<script type="application/ld+json">#{json}</script>) }
    meta = '<meta property="article:published_time" content="2026-12-21T10:00:00+09:00">'

    expect(parse(meta + json_ld['{"datePublished":"2026-12-20"}']).published_at).to eq(Time.utc(2026, 12, 21, 1))
    [
      '{"datePublished":"2026-12-20"}', '[{"@type":"Organization"},{"datePublished":"2026-12-20"}]',
      '{"@graph":[{"@type":"WebPage"},{"datePublished":"2026-12-20"}]}'
    ].each { |json| expect(parse(json_ld["{"] + json_ld[json]).published_at).to eq(Time.utc(2026, 12, 20)) }
    expect(parse("<time>2026-12-20</time>").published_at).to be_nil
  end

  it "http と https 以外の画像を捨てること" do
    ["javascript:alert(1)", "data:image/png;base64,AAAA", "https://user:pass@example.com/a.png",
     "http://["].each do |url|
      expect(parse(%(<meta property="og:image" content="#{url}">)).image_url).to be_nil
    end
  end

  it "UTF-8 以外の文字コードを、ヘッダーか meta 要素から見分けること" do
    html = "<p>#{sentence}</p>".encode("EUC-JP")

    expect(parse(html, content_type: "text/html; charset=EUC-JP").text).to eq(sentence)
    expect(parse(%(<meta charset="EUC-JP">).b + html.b, content_type: "text/html").text).to eq(sentence)
  end

  it "HTML でない応答と、解析できない HTML は、理由を付けて失敗すること" do
    expect { parse("%PDF", content_type: "application/pdf") }.to raise_error(Source::Crawling::Error, /HTML ではありません/)
    expect { parse("<div>" * 1000) }.to raise_error(Source::Crawling::Error, /読み取れませんでした/)
    expect { parse("a", content_type: "text/html; charset=unknown") }.to raise_error(Source::Crawling::Error)
  end
end
