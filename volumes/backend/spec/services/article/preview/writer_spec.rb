RSpec.describe Article::Preview::Writer do
  let(:article) { create_article(create_source) }
  let(:image_url) { "https://example.com/a.png" }

  before { freeze_time }

  it "冒頭の文章と画像の URL を残し、すぐに取りに行く予定にすること" do
    described_class.call(article, body: "本文" * 20, image_url:)

    expect(article.preview).to have_attributes(excerpt: "本文" * 20, image_url:, next_fetch_at: Time.current)
  end

  it "2回目は、冒頭の文章だけを新しくし、もう一度取りに行く予定にはしないこと" do
    described_class.call(article, body: "本文" * 20, image_url:)
    article.preview.update!(next_fetch_at: nil)

    described_class.call(article, body: "新しい" * 20, image_url: "https://example.com/b.png")
    described_class.call(article, body: nil, image_url: nil)

    expect(article.preview.reload).to have_attributes(excerpt: "新しい" * 20, image_url:, next_fetch_at: nil)
  end

  it "記事のページを先に読み終えていても、あとから RSS が画像を示したら、取りに行く予定にすること" do
    described_class.call(article, body: nil, image_url: nil)
    article.preview.update!(page_read_at: Time.current, next_fetch_at: nil, attempt_count: 1)

    described_class.call(article, body: nil, image_url:)

    expect(article.preview.reload).to have_attributes(image_url:, next_fetch_at: Time.current, attempt_count: 0)
  end

  it "取りに行く予定があれば、あとから RSS が画像を示しても、予定と試した回数を変えないこと" do
    described_class.call(article, body: nil, image_url: nil)
    article.preview.update!(next_fetch_at: 1.hour.from_now, attempt_count: 1)

    described_class.call(article, body: nil, image_url:)

    expect(article.preview.reload).to have_attributes(image_url:, next_fetch_at: 1.hour.from_now, attempt_count: 1)
  end
end
