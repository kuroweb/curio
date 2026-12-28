RSpec.describe Article::Crawling::SideParts do
  let(:sentence) { "この段落は、記事の本文として使えるだけの長さがあり、投稿者や日付だけの段落とは見分けられる。" }
  let(:paragraphs) { "<p>#{sentence}</p>" * 6 }

  # 本文の段落の間に部品を置き、残ったものを返す。
  def remaining(part)
    html = Nokogiri::HTML5.parse("<main>#{paragraphs}<div id=\"between\">#{part}</div>#{paragraphs}</main>")
    described_class.remove(html, base: "https://example.com/a")
    html.at_css("#between")&.inner_html.to_s
  end

  it "元のページで見えない要素を消すこと" do
    ["<p hidden>読み込めません</p>", '<p style="display: none">https://example.com/b</p>', "<dialog><p>確認</p></dialog>",
     '<div class="z-2 invisible"><p>読み込めません</p></div>', '<div role="tooltip"><p>著作権</p></div>',
     '<div class="license-tooltip"><p>著作権</p></div>'].each { |part| expect(remaining(part)).to eq("") }
  end

  it "押すと開く折りたたみとタブの中の文章を残すこと" do
    panels = %(<div role="region" hidden><p>#{sentence}</p></div><div role="tabpanel" hidden><p>#{sentence}</p></div>)
    controlled = %(<button aria-controls="more">開く</button><div id="more" hidden=""><p>#{sentence}</p></div>)

    [panels, controlled].each { |part| expect(remaining(part).scan(sentence).size).to eq(part.scan(sentence).size) }
  end

  it "読み込みを待つ埋め込みと、1枚ずつ見せる写真の並びを残すこと" do
    embed = '<iframe style="visibility: hidden" src="https://example.org/embed/1"></iframe>'
    slides = '<div aria-hidden="false"><img src="/1.png"></div><div aria-hidden="true"><img src="/2.png"></div>'

    expect(remaining(embed)).to include("embed/1")
    expect(remaining(slides)).to include("1.png", "2.png").and exclude('aria-hidden="true"')
  end

  it "文の中の要素は、部品の名前が付いていても残すこと" do
    expect(remaining('<p>この<span class="tooltip">用語</span>の説明</p>')).to include("用語")
  end

  it "広告のリンクだけの枠を消し、文の中の広告のリンクは残すこと" do
    link = '<a rel="nofollow sponsored" href="https://example.org/ad">広告の文</a>'

    expect(remaining("<div>#{link}</div>")).to exclude("広告の文")
    ["<p>安く買える店は#{link}。</p>", "<div>安く買える店は#{link}。</div>"].each do |part|
      expect(remaining(part)).to include("広告の文")
    end
  end

  it "共有のボタンや関連記事の名前が付いた要素を消し、部品のあるページの本文に付く名前と、見出しの id では消さないこと" do
    %w[article-share-links post__related].each do |name|
      expect(remaining(%(<div class="#{name}"><p>案内</p></div>))).to eq("")
    end
    %w[body-and-sidebar-left with-sidebar shared follow-up].each do |name|
      expect(remaining(%(<div class="#{name}"><p>本文</p></div>))).to include("本文")
    end
    expect(remaining('<section id="related-work"><h2>関連研究</h2><p>本文</p></section>')).to include("本文")
  end

  it "見出しが別のページへのリンクになっているカードを消し、題名のある記事は残すこと" do
    card = '<div class="card card-project"><p>English</p><h4>企画</h4><h4><a href="/b">別の企画の題名</a></h4></div>'
    teaser = %(<article><h3><a href="/c">別の記事の題名</a></h3><p>#{sentence}</p></article>)

    expect(remaining(card + teaser)).to eq("")
    expect(remaining('<article><h1><a href="/b">題名</a></h1></article>')).to include("題名")
    expect(remaining('<div class="card"><h3><a href="#x">この節の題名</a></h3></div>')).to include("この節の題名")
  end

  it "同じサイトの記事へのリンクが並ぶ欄を消し、ほかのサイトへのリンクが並ぶ参考資料は残すこと" do
    list = lambda do |host|
      items = %w[x y z].map { |id| %(<li><a href="#{host}/#{id}">資料の題名#{id}</a></li>) }
      "<section><h2>一覧</h2><ul>#{items.join}</ul></section>"
    end

    expect(remaining(list[""])).to eq("")
    expect(remaining(list["https://example.org"])).to include("資料の題名z")
  end

  it "同じサイトの寄付や購読の案内を、包む枠の画像ごと消し、ほかのサイトへのリンクがある段落は残すこと" do
    request = '<div><hr><div><img src="/logo.png"></div>' \
              '<div><p>活動を<a href="/?form=donate">寄付</a>で支えてください。</p></div></div>'

    expect(remaining(request)).to eq("")
    expect(remaining('<p>寄付は<a href="https://example.org/donate">こちら</a>の団体が受け付ける。</p>')).to include("団体")
    expect(remaining('<p>前に<a href="/netflix-membership-price">書いた</a>。</p>')).to include("書いた")
  end

  it "文章の多くが入った要素は、名前や状態によらず残すこと" do
    html = Nokogiri::HTML5.parse(%(<div class="sponsored" hidden>#{paragraphs}</div>))
    described_class.remove(html, base: "https://example.com/a")

    expect(html.css("p").size).to eq(6)
  end

  it "横の欄を、文章の半分より少なければ消すこと" do
    side = %(<div id="secondary">#{"<p>#{sentence}</p>" * 4}</div>)
    html = Nokogiri::HTML5.parse(%(<div id="primary">#{paragraphs}</div>#{side}))
    described_class.remove(html, base: "https://example.com/a")

    expect(html.css("p").size).to eq(6)
  end
end
