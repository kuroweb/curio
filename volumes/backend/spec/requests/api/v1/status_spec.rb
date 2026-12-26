RSpec.describe "GET /api/v1/status", type: :request do
  it "worker がまだ処理していなければ、処理時刻を null で返すこと" do
    get "/api/v1/status"

    assert_schema_conform(200)
    expect(response.parsed_body).to eq("database" => "ok", "worker_last_processed_at" => nil)
  end

  it "worker が最後に処理した時刻を返すこと" do
    WorkerHeartbeat.create!(id: 1, processed_at: Time.utc(2026, 1, 2, 3, 4, 5))

    get "/api/v1/status"

    assert_schema_conform(200)
    expect(response.parsed_body["worker_last_processed_at"]).to eq("2026-01-02T03:04:05.000Z")
  end

  it "DB に接続できなければ 503 を返すこと" do
    allow(WorkerHeartbeat).to receive(:last_processed_at).and_raise(ActiveRecord::ConnectionNotEstablished)

    get "/api/v1/status"

    assert_schema_conform(503)
    expect(response.parsed_body).to eq("database" => "unavailable", "worker_last_processed_at" => nil)
  end

  it "想定外の例外は、共通の形のエラーを 503 で返すこと" do
    allow(WorkerHeartbeat).to receive(:last_processed_at).and_raise("想定外")

    get "/api/v1/status"

    expect(response).to have_http_status(:service_unavailable)
    expect(response.parsed_body).to eq(
      "error" => { "code" => 503, "message" => "Internal Server Error.", "details" => [] }
    )
  end
end
