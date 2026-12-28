RSpec.describe Article::BodyImage::Enqueuer do
  let(:now) { Time.utc(2026, 6, 1) }

  let(:source) { create_source }

  before { travel_to(now) }

  def create_image(url = "https://example.com/a.png", source: self.source, posted_at: now)
    create_article(source, first_seen_at: posted_at).images.create!(url:, next_fetch_at: now)
  end

  def enqueued_ids
    SolidQueue::Job.order(:id).map { |job| job.arguments["arguments"].first }
  end

  it "同じ相手サイトには新しい記事から1つだけ入れ、別の相手サイトには同時に入れること" do
    old = create_image(posted_at: now - 1.hour)
    newest = create_image
    other = create_image("https://example.org/a.png", posted_at: now - 2.hours)

    described_class.call
    expect(enqueued_ids).to contain_exactly(newest.id, other.id)

    2.times { described_class.call }
    expect(enqueued_ids.drop(2)).to eq([old.id])
  end

  it "取れなければ1時間後にもう1回だけ入れること" do
    image = create_image

    [0.minutes, 59.minutes, 61.minutes, 3.hours].each do |elapsed|
      travel_to(now + elapsed)
      described_class.call
    end

    expect(enqueued_ids).to eq([image.id] * 2)
    expect(image.reload).to have_attributes(attempt_count: 2, next_fetch_at: nil)
  end

  it "7日より古い記事と、休止中の情報源の記事の画像は、調べないこと" do
    create_image(posted_at: now - 8.days)
    create_image(source: create_source(url: "https://example.org", enabled: false))

    described_class.call

    expect(enqueued_ids).to be_empty
  end
end
