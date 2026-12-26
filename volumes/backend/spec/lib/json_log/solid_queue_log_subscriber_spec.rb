RSpec.describe JsonLog::SolidQueueLogSubscriber, :json_log do
  it "Solid Queue のログを、項目に分けた JSON にすること" do
    lines = capture_json_log { SolidQueue.instrument(:release_claimed, job_id: 1, process_id: 2) }

    expect(lines).to include(include(level: "info", msg: "Solid Queue: Release claimed job", queue_job_id: 1,
                                     process_id: 2, duration_ms: be_a(Float)))
  end

  it "例外を、ほかのログと同じ項目に入れること" do
    error = RuntimeError.new("postgres://curio:secret@db/curio\n2行目")

    lines = capture_json_log { SolidQueue.instrument(:thread_error, error:) }

    expect(lines).to include(include(level: "error", msg: "Solid Queue: Error in thread", error: "RuntimeError",
                                     error_msg: "postgres://[FILTERED]@db/curio"))
  end
end
