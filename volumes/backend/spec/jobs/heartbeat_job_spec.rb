RSpec.describe HeartbeatJob do
  include ActiveSupport::Testing::TimeHelpers

  it "2回動いても1行のまま、処理時刻だけを更新すること" do
    first = Time.utc(2026, 1, 1, 0, 0)
    second = Time.utc(2026, 1, 1, 0, 1)

    travel_to(first) { described_class.perform_now }
    expect(WorkerHeartbeat.last_processed_at).to eq(first)

    travel_to(second) { described_class.perform_now }
    expect(WorkerHeartbeat.last_processed_at).to eq(second)
    expect(WorkerHeartbeat.count).to eq(1)
  end
end
