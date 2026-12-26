RSpec.describe Source::Crawling::EnqueueSyncJob do
  before { freeze_time }

  it "時刻の来た有効な情報源だけを、1回だけ登録すること" do
    due = create_source(next_fetch_at: 1.minute.ago)
    create_source(url: "https://example.com/later", next_fetch_at: 1.minute.from_now)
    create_source(url: "https://example.com/paused", next_fetch_at: 1.minute.ago, enabled: false)

    2.times { described_class.perform_now }

    expect(SolidQueue::Job.sole.arguments["arguments"]).to eq([due.id])
    expect(due.reload.next_fetch_at).to be > Time.current
  end
end
