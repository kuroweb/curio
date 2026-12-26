RSpec.describe JsonLog::RequestLogger, :json_log do
  def log_for(app, method: "GET", path: "/api/v1/status", **)
    lines = capture_json_log do
      Rack::MockRequest.new(described_class.new(app))
                       .request(method, path, { "action_dispatch.request_id" => "r-1", ** })
    end
    expect(lines.size).to eq(1)
    lines.sole
  end

  it "要求1件を1行にまとめること" do
    expect(log_for(->(_env) { [200, {}, []] }))
      .to include(level: "info", msg: "GET /api/v1/status 200", method: "GET", path: "/api/v1/status",
                  status: 200, duration_ms: be_a(Float), request_id: "r-1").and(exclude(:error))
  end

  it "query、本文、Cookie、認証情報を出さないこと" do
    line = log_for(->(_env) { [201, {}, []] },
                   method: "POST", path: "/api/v1/source/sources?token=secret-query", input: "secret-body",
                   "HTTP_COOKIE" => "secret-cookie", "HTTP_AUTHORIZATION" => "secret-authorization",
                   "HTTP_REFERER" => "https://curio.example/?secret-referer")

    expect(line.to_json).not_to include("secret")
  end

  it "controller で処理した例外のクラス、文言、呼び出し元の行を、同じ行に入れること" do
    allow(WorkerHeartbeat).to receive(:last_processed_at)
      .and_raise(ActiveRecord::StatementInvalid, "PG::NotNullViolation: ERROR\nDETAIL: secret")

    line = log_for(Api::V1::StatusController.action(:show))

    expect(line).to include(level: "error", status: 503, error: "ActiveRecord::StatementInvalid",
                            error_msg: "PG::NotNullViolation: ERROR",
                            trace: a_string_including("app/controllers/api/v1/status_controller.rb:"))
  end

  it "controller に届かなかった例外も、同じ行に入れること" do
    app = lambda do |env|
      env["action_dispatch.exception"] = RuntimeError.new("想定外")
      [500, {}, []]
    end

    expect(log_for(app)).to include(level: "error", status: 500, error: "RuntimeError", error_msg: "想定外")
  end

  it "要求の誤りによる例外は、本文の一部が入ることのある文言を出さないこと" do
    allow(WorkerHeartbeat).to receive(:last_processed_at).and_raise(ArgumentError, "secret")

    line = log_for(Api::V1::StatusController.action(:show))

    expect(line).to include(level: "info", status: 400, error: "ArgumentError").and(exclude(:error_msg))
  end

  it "死活確認の成功は出さず、失敗は出すこと" do
    log = lambda do |status|
      app = Rails::Rack::SilenceRequest.new(described_class.new(->(_env) { [status, {}, []] }), path: "/up")
      capture_json_log { Rack::MockRequest.new(app).get("/up") }
    end

    expect(log.call(200)).to be_empty
    expect(log.call(500).sole).to include(path: "/up", status: 500)
  end
end
