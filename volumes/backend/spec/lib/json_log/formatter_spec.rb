RSpec.describe JsonLog::Formatter do
  def parse_line(message, severity: "INFO")
    line = described_class.new.call(severity, Time.utc(2026, 1, 1), nil, message)
    expect(line.count("\n")).to eq(1)
    JSON.parse(line, symbolize_names: true)
  end

  it "時刻、レベル、文言を1行の JSON にすること" do
    expect(parse_line("1行目\n2行目", severity: "ERROR"))
      .to eq(time: "2026-01-01T00:00:00.000Z", level: "error", msg: "1行目\n2行目")
  end

  it "項目を渡すと、値のないものを除いて並べること" do
    expect(parse_line({ msg: "GET /", status: 200, error: nil, queues: ["a", 1] }))
      .to include(msg: "GET /", status: 200, queues: ["a", 1]).and(exclude(:error))
  end

  it "処理中の要求とジョブの ID だけを、文脈から足すこと" do
    Rails.event.set_context(request_id: "r-1", other: "x")

    expect(parse_line("文言")).to include(request_id: "r-1").and(exclude(:other))
  ensure
    Rails.event.clear_context
  end

  it "UTF-8 として正しくないバイトがあっても書けること" do
    expect(parse_line("a\xFFb".b)[:msg]).to eq("a\u{FFFD}b")
  end

  {
    "https://user:pass@example.com/feed" => "https://[FILTERED]@example.com/feed",
    "postgres://curio:p/a@ss@db/curio に接続できません" => "postgres://[FILTERED]@db/curio に接続できません",
    "https://user@mail.example:pass@example.com/feed" => "https://[FILTERED]@example.com/feed",
    "https://token@example.com/feed" => "https://[FILTERED]@example.com/feed",
    "redis://:pass@example.com/0" => "redis://[FILTERED]@example.com/0",
    "https://example.com/@user/feed" => "https://example.com/@user/feed",
    "https://example.com/feed?token=secret&a=1 を読めません" => "https://example.com/feed?[FILTERED] を読めません",
    "https://example.com/feed#secret" => "https://example.com/feed?[FILTERED]",
    "https://example.com/feed" => "https://example.com/feed"
  }.each do |text, masked|
    it "「#{text}」を「#{masked}」にすること" do
      expect(parse_line({ msg: "x", error_msg: text })[:error_msg]).to eq(masked)
    end
  end
end
