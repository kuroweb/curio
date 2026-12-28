RSpec.describe Article::DigestBatch::CandidateSelector do
  before { travel_to(Time.utc(2026, 1, 1, 21, 30)) }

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

  it "書き終えた記事、5回渡した記事、公開から7日を過ぎた記事、題名しかない日本語の記事を除くこと" do
    ArticleDigest.create!(article: add_article, finished_at: Time.current, labeled_at: Time.current)
    ArticleDigest.create!(article: add_article, attempt_count: 5)
    add_article(published_at: 8.days.ago)
    %w[最新の記事 ニュース].each { |title| ArticlePreview.create!(article: add_article(body: nil, title:)) }

    expect(described_class.call).to eq([])
  end

  it "本文も冒頭の文章もない記事は、題名が日本語でなければ選ぶこと" do
    article = add_article(body: nil, title: "Ruby Released")
    ArticlePreview.create!(article:)

    expect(described_class.call).to eq([article])
  end

  it "記事のページを読む予定の記事を待ち、読まない設定の記事は冒頭の文章だけで選ぶこと" do
    waiting, unreadable = Array.new(2) { add_article(body: nil) }
    [waiting, unreadable].each do |article|
      ArticlePreview.create!(article:, excerpt: "冒頭", image_url: "https://example.com/a.png",
                             next_fetch_at: Time.current)
    end
    unreadable.entries.sole.source.update!(read_article_pages: false)

    expect(described_class.call).to eq([unreadable])
    waiting.preview.update!(page_read_at: Time.current)
    expect(described_class.call).to contain_exactly(waiting, unreadable)
  end

  it "X のポストは、記事のページを読まない設定でも、本文を読むまで待つこと" do
    post = add_article(body: nil)
    post.update!(normalized_url: "https://x.com/i/status/20")
    post.entries.sole.source.update!(read_article_pages: false)
    ArticlePreview.create!(article: post, next_fetch_at: Time.current)

    expect(described_class.call).to be_empty
    post.preview.update!(excerpt: "冒頭", page_read_at: Time.current)
    expect(described_class.call).to eq([post])
  end

  it "記事のページの取得中と再試行を待つ間も待ち、画像だけを待つ記事は選ぶこと" do
    retrying = add_article(body: "短い本文")
    image_only = add_article(body: "あ" * 1000)
    ArticlePreview.create!(article: retrying, excerpt: "冒頭", image_url: "https://example.com/a.png",
                           next_fetch_at: 1.hour.from_now, attempt_count: 1)
    ArticlePreview.create!(article: image_only, excerpt: "冒頭", image_url: "https://example.com/a.png",
                           next_fetch_at: 1.hour.from_now, attempt_count: 1)

    expect(described_class.call).to eq([image_only])
  end

  it "朝の紙面を組む前は、公開から7日を過ぎたトレンドの記事も含めて、紙面の候補の記事だけを選ぶこと" do
    travel_to(Time.utc(2026, 1, 1, 20, 20))
    candidate = add_article(published_at: 1.hour.ago)
    add_article(published_at: 2.days.ago)
    ArticleDigest.create!(article: add_article(published_at: 2.days.ago), finished_at: Time.current)
    trending = add_article(published_at: 8.days.ago)
    trending_source = trending.entries.sole.source
    trending_source.update!(trending: true)
    create_article(trending_source, published_at: 9.days.ago).entries.sole.update!(first_seen_at: 2.days.ago)

    expect(described_class.call).to eq([candidate, trending])
  end

  it "その日の紙面の話題の記事を、渡した回数が多くても先に選ぶこと" do
    other, dropped, placed = [1, 2, 3].map { |hours| add_article(published_at: hours.hours.ago) }
    edition = Edition.create!(issued_on: Edition.today, status: :published)
    topic = edition.topics.create!(section: "brief", position: 1, headline: "話題")
    edition.edition_articles.create!(article: placed, edition_topic: topic, position: 1)
    edition.edition_articles.create!(article: dropped)
    ArticleDigest.create!(article: placed, attempt_count: 2)

    expect(described_class.call).to eq([placed, other, dropped])
  end

  it "30件までにすること" do
    source = create_source
    31.times { ArticleContent.create!(article: create_article(source), body: "本文") }

    expect(described_class.call.size).to eq(30)
  end

  it "要点がまだの記事のあとに、ラベルだけがまだの記事を、30日以内なら新しい順に選ぶこと" do
    _expired, old, new = [31, 9, 8].map do |days|
      add_article(published_at: days.days.ago).tap do |article|
        ArticleDigest.create!(article:, attempt_count: 1, finished_at: Time.current)
      end
    end
    undigested = add_article(published_at: 1.day.ago)

    expect(described_class.call).to eq([undigested, new, old])
    stub_const("#{described_class}::SIZE", 1)
    expect(described_class.call).to eq([undigested])
  end
end
