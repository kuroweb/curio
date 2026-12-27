RSpec.describe Source::Crawling::Enqueuer do
  let!(:source) { create_source(fetch_interval_minutes: 60) }

  before { travel_to(Time.utc(2026, 1, 1)) }

  it "ジョブを登録し、次回時刻を進めること" do
    described_class.call(source)

    expect(source.reload).to have_attributes(next_fetch_at: 1.hour.from_now, fetch_queued_at: Time.current)
    expect(SolidQueue::Job.sole).to have_attributes(class_name: "Source::Crawling::SyncJob", queue_name: "fetch",
                                                    concurrency_key: "Site/example.com")
  end

  it "次回時刻の更新が取り消されたら、ジョブの登録も取り消されること" do
    Source.transaction(requires_new: true) do
      described_class.call(source)
      raise ActiveRecord::Rollback
    end

    expect(SolidQueue::Job.count).to eq(0)
    expect(source.reload.fetch_queued_at).to be_nil
  end

  it "取得を待っている間は、二重に登録しないこと" do
    2.times { described_class.call(source) }

    expect(SolidQueue::Job.count).to eq(1)
  end

  it "休止中の情報源は登録しないこと" do
    source.update!(enabled: false)

    expect { described_class.call(source) }.to raise_error(ArgumentError, "休止中の情報源は取得できません")
  end

  it "振り分けの途中で情報源が消されたら、何もしないこと" do
    Source.find(source.id).destroy!

    expect { described_class.call_if_due(source) }.not_to raise_error
    expect(SolidQueue::Job.count).to eq(0)
  end
end
