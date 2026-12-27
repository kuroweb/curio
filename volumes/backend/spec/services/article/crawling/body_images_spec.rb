RSpec.describe Article::Crawling::BodyImages do
  def images(html)
    fragment = Nokogiri::HTML5.fragment(html)
    described_class.call(fragment, base: "https://example.com/posts/1")
    fragment.css("img").map { |image| [image["src"], image[described_class::CAPTION]] }
  end

  it "相対 URL を絶対 URL にし、遅れて読み込む画像は、仮の画像でなく本来の URL を使うこと" do
    html = "<img src='/a.png'><img src='data:image/gif;base64,AA' data-src='b.png'>" \
           "<img src='/dummy.gif' data-original='//cdn.example.com/c.png'>"

    expect(images(html).map(&:first))
      .to eq(%w[https://example.com/a.png https://example.com/posts/b.png https://cdn.example.com/c.png])
  end

  it "http と https のほかの URL、小さい画像、投稿者の写真を除くこと" do
    html = "<img><img src='data:image/png;base64,AA'><img src='javascript:alert(1)'>" \
           "<img src='/me.png' class='rounded-full size-4'><img src='/avatars/1.png'>" \
           "<img src='/pixel.gif' width='1' height='1'>" \
           "<img src='/icon.png' width='40px'><img src='/code.png' width='600' height='20'>" \
           "<img src='/a.png' width='100%' height='auto'>"

    expect(images(html).map(&:first)).to eq(%w[https://example.com/code.png https://example.com/a.png])
  end

  it "JavaScript が動かないときの画像を使い、計測用の画像は使わないこと" do
    html = "<noscript><img src='/a.png' alt='図'><p>JavaScript を有効にしてください</p></noscript>" \
           "<noscript><img src='/count'></noscript>"

    expect(images(html).map(&:first)).to eq(%w[https://example.com/a.png])
  end

  it "figure の説明を、中の最後の画像に付けること" do
    html = "<figure><img src='/a.png'><img src='/b.png'><figcaption>図1\n 流れ</figcaption></figure>" \
           "<figure><figcaption>表</figcaption></figure>"

    expect(images(html)).to eq([["https://example.com/a.png", nil], ["https://example.com/b.png", "図1 流れ"]])
  end
end
