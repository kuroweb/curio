RSpec.describe Article::Crawling::Enqueuer do
  let(:now) { Time.utc(2026, 6, 1) }
  let(:source) { create_source }

  before { travel_to(now) }

  def create_preview(source: self.source, posted_at: now, **attributes)
    article = create_article(source, first_seen_at: posted_at)
    ArticlePreview.create!({ article:, next_fetch_at: now }.merge(attributes))
  end

  def enqueued_ids
    SolidQueue::Job.order(:id).map { |job| job.arguments["arguments"].first }
  end

  it "同じ相手サイトには新しい記事から1つだけ入れ、別の相手サイトには同時に入れること" do
    old = create_preview(posted_at: now - 1.hour)
    newest = create_preview
    image = create_preview(page_read_at: now, image_url: "https://cdn.example.org/a.png", posted_at: now - 2.hours)

    described_class.call
    expect(enqueued_ids).to contain_exactly(newest.id, image.id)

    2.times { described_class.call }
    expect(enqueued_ids.last).to eq(old.id)
    expect(enqueued_ids.size).to eq(3)
  end

  it "2,000文字を超える画像の URL も取りに行くこと" do
    image = create_preview(excerpt: "冒頭", image_url: "https://example.org/a.png?txt=#{'a' * 2500}")

    described_class.call

    expect(enqueued_ids).to eq([image.id])
  end

  it "取れなければ1時間後にもう1回だけ入れること" do
    preview = create_preview

    [0.minutes, 59.minutes, 61.minutes, 3.hours].each do |elapsed|
      travel_to(now + elapsed)
      described_class.call
    end

    expect(enqueued_ids).to eq([preview.id] * 2)
    expect(preview.reload).to have_attributes(attempt_count: 2, next_fetch_at: nil)
  end

  it "読み直しは新しい記事のあとに1回だけ入れること" do
    reread = create_preview(reread_requested: true, page_read_at: now, excerpt: "冒頭")
    unread = create_preview(posted_at: now - 1.hour)

    described_class.call
    expect(enqueued_ids).to eq([unread.id])

    [1.minute, 3.hours].each do |elapsed|
      travel_to(now + elapsed)
      unread.update!(next_fetch_at: nil)
      described_class.call
    end
    expect(enqueued_ids).to eq([unread.id, reread.id])
  end

  it "7日より古い記事と、休止中の情報源の記事は、取りに行かないこと" do
    create_preview(posted_at: now - 8.days, image_url: "https://example.com/a.png")
    create_preview(source: create_source(url: "https://example.org", enabled: false))

    described_class.call

    expect(enqueued_ids).to be_empty
  end

  it "記事のページを読まない情報源では、RSS の画像だけを取りに行くこと" do
    source.update!(read_article_pages: false)
    create_preview
    image = create_preview(image_url: "https://example.org/a.png")

    described_class.call

    expect(enqueued_ids).to eq([image.id])
    expect(image.reload.target_url).to eq("https://example.org/a.png")
  end

  it "Hacker News の投稿のページは、読みに行かないこと" do
    preview = create_preview
    preview.article.entries.sole.update!(url: "https://news.ycombinator.com/item?id=1")

    described_class.call

    expect(enqueued_ids).to be_empty
    expect(preview.reload.next_fetch_at).to be_nil
  end

  it "X のポストは、記事のページを読まない情報源でも読みに行き、取れなくても取り直さないこと" do
    source.update!(read_article_pages: false)
    preview = create_preview
    preview.article.update!(normalized_url: "https://x.com/i/status/20")

    [0.minutes, 61.minutes].each do |elapsed|
      travel_to(now + elapsed)
      described_class.call
    end

    expect(enqueued_ids).to eq([preview.id])
    expect(preview.reload).to have_attributes(target_url: start_with("https://publish.x.com/oembed?"), attempt_count: 1,
                                              next_fetch_at: nil)
  end

  it "取りに行ける URL がなければ、予定を消すこと" do
    preview = create_preview
    preview.article.entries.update_all(url: nil) # rubocop:disable Rails/SkipsModelValidations

    described_class.call

    expect(enqueued_ids).to be_empty
    expect(preview.reload.next_fetch_at).to be_nil
  end
end
