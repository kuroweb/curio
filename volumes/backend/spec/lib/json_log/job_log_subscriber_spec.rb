RSpec.describe JsonLog::JobLogSubscriber, :json_log do
  before { stub_resolver }

  it "ジョブのクラス、ID、結果、所要時間を1行にまとめること" do
    job = HeartbeatJob.new

    expect(capture_json_log { job.perform_now }.sole)
      .to include(level: "info", msg: "HeartbeatJob succeeded", job: "HeartbeatJob", job_id: job.job_id,
                  queue: "default", result: "succeeded", duration_ms: be_a(Float))
  end

  it "失敗したジョブの例外を同じ行に入れること" do
    allow(WorkerHeartbeat::Writer).to receive(:call).and_raise("https://user:pass@example.com に接続できません")

    lines = capture_json_log { expect { HeartbeatJob.perform_now }.to raise_error(RuntimeError) }

    expect(lines.sole).to include(level: "error", result: "failed", error: "RuntimeError",
                                  error_msg: "https://[FILTERED]@example.com に接続できません",
                                  trace: a_string_including("app/jobs/heartbeat_job.rb:"))
  end

  it "登録し直したジョブを、成功と見分けられること" do
    source = create_source
    Site.create!(host: "example.com", next_available_at: 10.seconds.from_now)

    expect(capture_json_log { Source::Crawling::SyncJob.perform_now(source.id) }.sole)
      .to include(level: "info", result: "retried")
  end

  it "捨てたジョブを、成功と見分けられること" do
    source = create_source
    allow(Source::Crawling::Syncer).to receive(:new).and_raise(ActiveRecord::RecordNotFound, "ない")

    expect(capture_json_log { Source::Crawling::SyncJob.perform_now(source.id) }.sole)
      .to include(level: "warn", result: "discarded", error: "ActiveRecord::RecordNotFound")
  end

  it "ジョブの引数を出さないこと" do
    job_class = stub_const("SecretArgumentJob", Class.new(ApplicationJob) { def perform(_value) = nil })

    lines = capture_json_log do
      job_class.perform_later("secret")
      job_class.perform_now("secret")
    end

    expect(lines.sole).to include(job: "SecretArgumentJob")
    expect(lines.to_json).not_to include('"secret"')
  end

  it "プロキシの一覧を取り直せなくても、一覧の URL と認証情報を出さないこと" do
    list_url = "https://list-user:secret-pass@proxy-list.example/secret-path?secret-query"
    stub_const("ENV", ENV.to_h.merge("DYNAMIC_PROXY_LIST_URL" => list_url))
    list = Source::Crawling::Proxy::List.send(:new)
    allow(Source::Crawling::Proxy::List).to receive(:instance).and_return(list)
    stub_request(:get, /proxy-list/).to_return(body: "secret-host:80:secret-user:secret-pass").then.to_raise("secret")
    list.sample(1)

    lines = travel_to(25.hours.from_now) do
      stub_request(:get, /example\.com/).to_raise(Errno::ECONNREFUSED.new("secret-host:80"))
      capture_json_log { Source::Crawling::SyncJob.perform_now(create_source.id) }
    end

    expect(lines.pluck(:level)).to eq(%w[warn info])
    expect(lines).to all(include(job: "Source::Crawling::SyncJob"))
    expect(lines.to_json).not_to match(/secret|list-user|proxy-list/)
  end
end
