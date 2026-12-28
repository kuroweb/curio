RSpec.describe Article::BodyImage::Writer do
  let(:article) { create_article }

  def figure(url, attributes = "")
    %(<figure><img src="#{url}" alt=""#{attributes}></figure>)
  end

  def urls
    ArticleImage.order(:id).pluck(:url)
  end

  it "画面に出す本文の、大きさの分からない画像だけを、1回ずつ選ぶこと" do
    content = ArticleContent.create!(
      article:, body_html: figure("https://example.com/rss.png"),
      page_body_html: "<p>長い本文</p>#{figure('https://example.com/a.png?w=1&amp;h=2')}" \
                      "#{figure('https://example.com/b.png', ' width="800" height="600"')}"
    )

    2.times { described_class.call(content) }

    expect(urls).to eq(["https://example.com/a.png?w=1&h=2"])
  end

  it "本文が変わっても、1つの記事で20枚までにすること" do
    content = ArticleContent.new(article:)

    [1..15, 16..40].each do |numbers|
      content.update!(page_body_html: numbers.map { |number| figure("https://example.com/#{number}.png") }.join)
      described_class.call(content)
    end

    expect(urls).to eq((1..20).map { |number| "https://example.com/#{number}.png" })
  end
end
