RSpec.describe "GET /api/status", type: :request do
  it "worker がまだ処理していなければ、処理時刻を null で返すこと" do
    get "/api/status"

    assert_schema_conform(200)
    expect(response.parsed_body).to eq("database" => "ok", "worker_last_processed_at" => nil)
  end

  it "worker が最後に処理した時刻を返すこと" do
    WorkerHeartbeat.create!(id: 1, processed_at: Time.utc(2026, 1, 2, 3, 4, 5))

    get "/api/status"

    assert_schema_conform(200)
    expect(response.parsed_body["worker_last_processed_at"]).to eq("2026-01-02T03:04:05.000Z")
  end

  it "DB に接続できなければ 503 を返すこと" do
    allow(WorkerHeartbeat).to receive(:last_processed_at).and_raise(ActiveRecord::ConnectionNotEstablished)

    get "/api/status"

    assert_schema_conform(503)
    expect(response.parsed_body).to eq("database" => "unavailable", "worker_last_processed_at" => nil)
  end
end
