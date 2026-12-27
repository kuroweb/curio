RSpec.describe Article::DigestBatch::CandidateSelector do
  def add_article(body: "本文", **attributes)
    create_article(create_source(url: "https://example.com/#{SecureRandom.hex}"), **attributes).tap do |article|
      ArticleContent.create!(article:, body:) if body
    end
  end

  it "渡した回数の少ない順に、その中では新しい順に選ぶこと" do
    retried = add_article(published_at: 1.hour.ago)
    ArticleDigest.create!(article: retried, attempt_count: 1)
    old, new = [3, 2].map { |hours| add_article(published_at: hours.hours.ago) }

    expect(described_class.call).to eq([new, old, retried])
  end

  it "書き終えた記事、5回渡した記事、公開から7日を過ぎた記事、本文も冒頭の文章もない記事を除くこと" do
    ArticleDigest.create!(article: add_article, finished_at: Time.current)
    ArticleDigest.create!(article: add_article, attempt_count: 5)
    add_article(published_at: 8.days.ago)
    ArticlePreview.create!(article: add_article(body: nil))

    expect(described_class.call).to eq([])
  end

  it "記事のページを読む予定の記事を待ち、読まない設定の記事は冒頭の文章だけで選ぶこと" do
    waiting, unreadable = Array.new(2) { add_article(body: nil) }
    [waiting, unreadable].each do |article|
      ArticlePreview.create!(article:, excerpt: "冒頭", next_fetch_at: Time.current)
    end
    unreadable.entries.sole.source.update!(read_article_pages: false)

    expect(described_class.call).to eq([unreadable])
    waiting.preview.update!(page_read_at: Time.current)
    expect(described_class.call).to contain_exactly(waiting, unreadable)
  end

  it "30件までにすること" do
    source = create_source
    31.times { ArticleContent.create!(article: create_article(source), body: "本文") }

    expect(described_class.call.size).to eq(30)
  end
end
