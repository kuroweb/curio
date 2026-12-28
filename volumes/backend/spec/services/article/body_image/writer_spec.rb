RSpec.describe Article::BodyImage::Writer do
  let(:article) { create_article }

  def figure(url, attributes = "")
    %(<figure><img src="#{url}" alt=""#{attributes}></figure>)
  end

  def urls
    ArticleImage.order(:id).pluck(:url)
  end

  it "画面に出す本文の、大きさの分からない画像だけを、SVG を除いて1回ずつ選ぶこと" do
    content = ArticleContent.create!(
      article:, body_html: figure("https://example.com/rss.png"),
      page_body_html: "<p>長い本文</p>#{figure('https://example.com/a.png?w=1&amp;h=2')}" \
                      "#{figure('https://example.com/c.SVG?v=1')}" \
                      "#{figure('https://example.com/b.png', ' width="800" height="600"')}"
    )

    2.times { described_class.call(content) }

    expect(urls).to eq(["https://example.com/a.png?w=1&h=2"])
  end

  describe "本文が替わったとき" do
    let(:content) { ArticleContent.new(article:) }

    def list(numbers)
      content.update!(page_body_html: numbers.map { |number| figure("https://example.com/#{number}.png") }.join)
      described_class.call(content)
    end

    def numbers
      urls.map { |url| url[/\d+/].to_i }
    end

    it "いまの本文にない画像は、調べに行く前なら除き、いまの本文から20枚まで選ぶこと" do
      list(1..15)
      list(15..40)

      expect(numbers).to eq((15..34).to_a)
    end

    it "調べに行った画像は残し、合わせて20枚までにすること" do
      list(1..15)
      article.images.update_all(attempt_count: 1) # rubocop:disable Rails/SkipsModelValidations
      list(16..40)

      expect(numbers).to eq((1..20).to_a)
    end
  end
end
