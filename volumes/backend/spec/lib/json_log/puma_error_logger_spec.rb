require "puma"
require "puma/log_writer"

RSpec.describe JsonLog::PumaErrorLogger do
  it "要求の query を出さずに、例外を1行の JSON にすること" do
    output = StringIO.new
    error_logger = Class.new(Puma::ErrorLogger) { prepend JsonLog::PumaErrorLogger }.new(output)
    request = Struct.new(:env).new({ "REQUEST_METHOD" => "GET", "QUERY_STRING" => "secret" })

    error_logger.info(text: "HTTP parse error", error: RuntimeError.new("不正"), req: request)

    expect(output.string.lines.size).to eq(1)
    expect(JSON.parse(output.string)).to include("level" => "error", "msg" => "Puma: HTTP parse error",
                                                 "error" => "RuntimeError", "error_msg" => "不正")
    expect(output.string).not_to include("secret")
  end
end
