RSpec.describe "GET /api/v1/status", type: :request do
  it "worker がまだ処理しておらず、紙面もなければ、どちらも null で返すこと" do
    get "/api/v1/status"

    assert_schema_conform(200)
    expect(response.parsed_body).to include("database" => "ok", "worker_last_processed_at" => nil,
                                            "latest_edition" => nil)
  end

  it "worker が最後に処理した時刻を返すこと" do
    WorkerHeartbeat.create!(id: 1, processed_at: Time.utc(2026, 1, 2, 3, 4, 5))

    get "/api/v1/status"

    assert_schema_conform(200)
    expect(response.parsed_body["worker_last_processed_at"]).to eq("2026-01-02T03:04:05.000Z")
  end

  it "組み終えていないものも含めて、最も新しい紙面の状態を返すこと" do
    Edition.create!(issued_on: Date.new(2026, 1, 2), status: :failed)
    Edition.create!(issued_on: Date.new(2026, 1, 1), status: :published)

    get "/api/v1/status"

    assert_schema_conform(200)
    expect(response.parsed_body["latest_edition"]).to eq("issued_on" => "2026-01-02", "status" => "failed")
  end

  it "候補の記事がなくて組んでいないことを返すこと" do
    Edition.create!(issued_on: Date.new(2026, 1, 2), status: :no_candidates)

    get "/api/v1/status"

    assert_schema_conform(200)
    expect(response.parsed_body["latest_edition"]).to eq("issued_on" => "2026-01-02", "status" => "no_candidates")
  end

  it "LLM の利用量を、今日から新しい順に7日分返すこと" do
    travel_to(Time.utc(2026, 1, 10, 3))
    LlmCall.create!(purpose: "article_digest", cost_usd: 0.012345, model: "a", prompt_version: "a")

    get "/api/v1/status"

    assert_schema_conform(200)
    usage = response.parsed_body["llm_usage"]
    expect(usage.size).to eq(7)
    expect(usage.first).to eq(
      "date" => "2026-01-10", "call_count" => 1, "cost_usd" => 0.012345,
      "purposes" => [{ "purpose" => "article_digest", "call_count" => 1, "cost_usd" => 0.012345 }]
    )
  end

  it "LLM のどの用途の呼び出しも、API スキーマに合う形で返すこと" do
    edition = Edition.create!(issued_on: Edition.today, status: :composing)
    LlmCall.purposes.each_key { |purpose| LlmCall.create!(purpose:, edition:, model: "a", prompt_version: "a") }

    get "/api/v1/status"

    assert_schema_conform(200)
    expect(response.parsed_body["llm_usage"].first["purposes"].pluck("purpose")).to match_array(LlmCall.purposes.keys)
  end

  it "DB に接続できなければ 503 を返すこと" do
    allow(WorkerHeartbeat).to receive(:last_processed_at).and_raise(ActiveRecord::ConnectionNotEstablished)

    get "/api/v1/status"

    assert_schema_conform(503)
    expect(response.parsed_body).to eq("database" => "unavailable", "worker_last_processed_at" => nil,
                                       "latest_edition" => nil, "llm_usage" => nil)
  end

  it "想定外の例外は、共通の形のエラーを 503 で返すこと" do
    allow(WorkerHeartbeat).to receive(:last_processed_at).and_raise("想定外")

    get "/api/v1/status"

    expect(response).to have_http_status(:service_unavailable)
    expect(response.parsed_body).to eq(
      "error" => { "code" => 503, "message" => "サーバーでエラーが起きました", "details" => [] }
    )
  end
end
