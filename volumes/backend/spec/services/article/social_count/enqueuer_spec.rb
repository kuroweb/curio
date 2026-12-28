RSpec.describe Article::SocialCount::Enqueuer do
  let(:now) { Time.utc(2026, 6, 1) }
  let(:source) { create_source }

  before { travel_to(now) }

  def create_count(kind = "zenn_like", source: self.source, first_seen_at: now, **attributes)
    create_article(source, first_seen_at:).social_counts.create!(kind:, next_fetch_at: now, **attributes)
  end

  def enqueued_ids
    SolidQueue::Job.order(:id).map { |job| job.arguments["arguments"].first }
  end

  it "同じ相手サイトには、まだ数のない記事から1つだけ入れ、別の相手サイトには同時に入れること" do
    counted = create_count(count: 1, counted_at: now - 1.day)
    uncounted = create_count
    qiita = create_count("qiita_like")

    described_class.call
    expect(enqueued_ids).to contain_exactly(uncounted.id, qiita.id)

    2.times { described_class.call }
    expect(enqueued_ids.drop(2)).to eq([counted.id])
  end

  it "同じ時刻に動く記事のページの取得と重ならないよう、ずらして動かすこと" do
    create_count

    described_class.call

    expect(SolidQueue::Job.sole.scheduled_at).to eq(now + 30.seconds)
  end

  it "見つけてから7日の間、1日1回だけ入れること" do
    social_count = create_count

    (0..(24 * 9)).each do |hour|
      travel_to(now + hour.hours)
      described_class.call
    end

    expect(enqueued_ids).to eq([social_count.id] * 8)
    expect(social_count.reload.next_fetch_at).to be_nil
  end

  it "見つけてから7日を過ぎた記事と、休止中の情報源だけの記事と、予定のない数は、取りに行かないこと" do
    create_count(first_seen_at: now - 8.days)
    create_count(source: create_source(url: "https://example.org", enabled: false))
    create_count("hatena_bookmark", next_fetch_at: nil, count: 1)

    described_class.call

    expect(enqueued_ids).to be_empty
  end
end
